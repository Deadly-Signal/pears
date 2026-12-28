// SPDX-License-Identifier: MIT
//
// Reconstructs a standalone Mach-O from an image stored in a dyld shared
// cache. See extract.hpp for the approach.

#include "extract.hpp"

#include <fcntl.h>
#include <unistd.h>

#include <filesystem>
#include <unordered_map>
#include <vector>

#include "slide.hpp"

namespace dsc {

namespace {

// Parsed LC_SEGMENT_64 metadata.
struct ParsedSegment {
    size_t cmdOffset = 0;  // offset into load-command buffer
    std::string name;
    uint64_t vmaddr = 0;
    uint64_t vmsize = 0;
    uint64_t fileoff = 0;
    uint64_t filesize = 0;
    uint32_t nsects = 0;
    bool isLinkedit = false;
};

// Basic view over one load command in the header buffer.
struct LoadCommandView {
    uint32_t cmd = 0;
    uint32_t cmdsize = 0;
    size_t offset = 0;
};

// Appends pieces of the cache's shared __LINKEDIT to a compact new blob.
struct LinkeditBuilder {
    uint64_t linkeditVm = 0;
    uint64_t oldFileOff = 0;
    uint64_t oldFileSize = 0;
    uint64_t newBaseFileOff = 0;  // output file offset of rebuilt __LINKEDIT
    std::vector<uint8_t> blob;
    uint64_t chunks = 0;

    // Append arbitrary bytes, returning the new output file offset.
    uint32_t addBytes(std::span<const uint8_t> data, uint64_t align = 8) {
        uint64_t aligned = alignUp(blob.size(), align);
        blob.resize(static_cast<size_t>(aligned), 0);
        auto newOff = static_cast<uint32_t>(newBaseFileOff + aligned);
        blob.insert(blob.end(), data.begin(), data.end());
        ++chunks;
        return newOff;
    }

    // Append a slice of the cache's __LINKEDIT addressed by its old cache file
    // offset. Returns the new output file offset of the slice.
    std::expected<uint32_t, std::string> addChunk(uint64_t origOff,
                                                  uint64_t size,
                                                  uint64_t align = 8) {
        if (size == 0) {
            return static_cast<uint32_t>(newBaseFileOff + blob.size());
        }
        if (origOff < oldFileOff || origOff + size > oldFileOff + oldFileSize) {
            return std::unexpected(std::format(
                "linkedit slice 0x{:x}+0x{:x} outside __LINKEDIT "
                "(off 0x{:x} size 0x{:x})",
                origOff, size, oldFileOff, oldFileSize));
        }
        uint64_t vm = linkeditVm + (origOff - oldFileOff);
        auto data = readVm(vm, size);
        if (!data) {
            return std::unexpected(data.error());
        }
        uint64_t aligned = alignUp(blob.size(), align);
        blob.resize(static_cast<size_t>(aligned), 0);
        auto newOff = static_cast<uint32_t>(newBaseFileOff + aligned);
        blob.insert(blob.end(), data->begin(), data->end());
        ++chunks;
        dbg(2, "  linkedit chunk orig 0x{:x}+0x{:x} -> out 0x{:x}", origOff,
            size, newOff);
        return newOff;
    }
};

// Build a filtered symbol string table and rewrite n_strx in `nlist`.
std::expected<std::vector<uint8_t>, std::string> rebuildSymtab(
    std::vector<uint8_t>& nlist, uint32_t nsyms,
    std::span<const uint8_t> oldStr) {
    std::vector<uint8_t> newStr;
    newStr.reserve(1 << 20);
    newStr.push_back(0);
    std::unordered_map<uint32_t, uint32_t> strMap;
    uint64_t badStrx = 0;
    for (uint32_t i = 0; i < nsyms; ++i) {
        size_t entryOff = static_cast<size_t>(i) * 16;
        uint32_t strx = readLe<uint32_t>(nlist, entryOff);
        uint32_t newStrx = 0;
        if (strx != 0 && strx < oldStr.size()) {
            auto it = strMap.find(strx);
            if (it != strMap.end()) {
                newStrx = it->second;
            } else {
                const char* begin =
                    reinterpret_cast<const char*>(oldStr.data() + strx);
                size_t maxLen = oldStr.size() - strx;
                size_t len = strnlen(begin, maxLen);
                newStrx = static_cast<uint32_t>(newStr.size());
                newStr.insert(newStr.end(), begin, begin + len);
                newStr.push_back(0);
                strMap.emplace(strx, newStrx);
            }
        } else if (strx != 0) {
            ++badStrx;
        }
        writeLe<uint32_t>(nlist, entryOff, newStrx);
    }
    if (badStrx) {
        dbg(1, "  warning: {} symbols had invalid string offsets", badStrx);
    }
    return newStr;
}

}  // namespace

std::expected<ExtractResult, std::string> extractImage(
    CacheFile& mainCache, const ImageEntry& image, const std::string& outPath) {
    (void)mainCache;  // cache set is accessed through allCaches()
    auto fullHeader = readVm(image.loadAddress, sizeof(MachHeader64));
    if (!fullHeader) {
        return std::unexpected(fullHeader.error());
    }
    MachHeader64 mh{};
    std::memcpy(&mh, fullHeader->data(), sizeof(mh));
    if (mh.magic != 0xfeedfacf) {
        return std::unexpected(
            std::format("not a 64-bit Mach-O at 0x{:x}: magic 0x{:x}",
                        image.loadAddress, mh.magic));
    }
    uint64_t cmdBytes = static_cast<uint64_t>(mh.sizeofcmds);
    if (cmdBytes > 64 * 1024 * 1024) {
        return std::unexpected("unreasonable sizeofcmds");
    }
    auto hdrRes = readVm(image.loadAddress, sizeof(MachHeader64) + cmdBytes);
    if (!hdrRes) {
        return std::unexpected(hdrRes.error());
    }
    std::vector<uint8_t> hdr = std::move(*hdrRes);
    dbg(1, "image {} at 0x{:x}: {} load commands ({} bytes)", image.path,
        image.loadAddress, mh.ncmds, mh.sizeofcmds);

    // First pass: collect load commands and segments.
    std::vector<LoadCommandView> cmds;
    std::vector<ParsedSegment> segments;
    size_t p = sizeof(MachHeader64);
    for (uint32_t i = 0; i < mh.ncmds; ++i) {
        if (p + 8 > hdr.size()) {
            return std::unexpected("load command table truncated");
        }
        uint32_t cmd = readLe<uint32_t>(hdr, p);
        uint32_t cmdsize = readLe<uint32_t>(hdr, p + 4);
        if (cmdsize < 8 || p + cmdsize > hdr.size()) {
            return std::unexpected(std::format(
                "bad load command {} (cmd 0x{:x}, size {})", i, cmd, cmdsize));
        }
        cmds.push_back({cmd, cmdsize, p});
        if (cmd == kLcSegment64) {
            if (cmdsize < sizeof(SegmentCommand64)) {
                return std::unexpected("short LC_SEGMENT_64");
            }
            SegmentCommand64 seg{};
            std::memcpy(&seg, hdr.data() + p, sizeof(seg));
            ParsedSegment ps;
            ps.cmdOffset = p;
            ps.name = fixedName(seg.segname);
            ps.vmaddr = seg.vmaddr;
            ps.vmsize = seg.vmsize;
            ps.fileoff = seg.fileoff;
            ps.filesize = seg.filesize;
            ps.nsects = seg.nsects;
            ps.isLinkedit = ps.name == "__LINKEDIT";
            if (sizeof(SegmentCommand64) +
                    static_cast<uint64_t>(seg.nsects) * sizeof(Section64) >
                cmdsize) {
                return std::unexpected("segment sections exceed command size");
            }
            segments.push_back(std::move(ps));
        }
        p += cmdsize;
    }
    if (segments.empty()) {
        return std::unexpected("no segments in image");
    }
    const ParsedSegment* linkedit = nullptr;
    for (const auto& s : segments) {
        if (s.isLinkedit) {
            linkedit = &s;
        }
    }
    if (!linkedit) {
        return std::unexpected("no __LINKEDIT segment");
    }

    // Layout non-linkedit segments sequentially (page aligned), keeping
    // original vmaddrs so that pointers in data remain valid.
    struct SegmentOut {
        size_t segIndex;
        uint64_t newFileOff;
        uint64_t rebased;
        std::vector<uint8_t> data;
    };
    std::vector<SegmentOut> outs;
    uint64_t cursor = 0;
    uint64_t totalRebased = 0;
    bool first = true;
    for (size_t i = 0; i < segments.size(); ++i) {
        const auto& s = segments[i];
        if (s.isLinkedit) {
            continue;
        }
        if (s.filesize > 0 && s.filesize > s.vmsize) {
            return std::unexpected(std::format(
                "segment {} filesize 0x{:x} > vmsize 0x{:x}", s.name,
                s.filesize, s.vmsize));
        }
        uint64_t newOff = first ? 0 : alignUp(cursor, kPageAlign);
        first = false;
        auto data = readVm(s.vmaddr, s.filesize);
        if (!data) {
            return std::unexpected(
                std::format("segment {}: {}", s.name, data.error()));
        }
        Located loc = locateVm(s.vmaddr);
        if (!loc.cache) {
            return std::unexpected("cannot locate segment mapping");
        }
        auto rebased = applySlideInfo(*loc.cache, *data, s.vmaddr, s.filesize);
        if (!rebased) {
            return std::unexpected(
                std::format("slide info ({}): {}", s.name, rebased.error()));
        }
        totalRebased += *rebased;
        dbg(1, "  segment {:16} vm 0x{:x} size 0x{:x} -> file 0x{:x} "
               "(rebased {})",
            s.name, s.vmaddr, s.filesize, newOff, *rebased);
        cursor = newOff + s.filesize;
        outs.push_back({i, newOff, *rebased, std::move(*data)});
    }
    // The Mach-O header must sit at file offset 0, which requires __TEXT to
    // be the first non-linkedit segment. True for every cached image.
    if (outs.empty() || segments[outs[0].segIndex].name != "__TEXT") {
        return std::unexpected("__TEXT is not the first segment");
    }

    uint64_t newLinkeditOff = alignUp(cursor, kPageAlign);
    LinkeditBuilder lb;
    lb.linkeditVm = linkedit->vmaddr;
    lb.oldFileOff = linkedit->fileoff;
    lb.oldFileSize = linkedit->filesize;
    lb.newBaseFileOff = newLinkeditOff;

    // Patch segment fileoff and section offsets in `hdr`.
    for (const auto& o : outs) {
        const auto& s = segments[o.segIndex];
        writeLe<uint64_t>(hdr, s.cmdOffset + offsetof(SegmentCommand64, fileoff),
                          o.newFileOff);
        for (uint32_t si = 0; si < s.nsects; ++si) {
            size_t secOff = s.cmdOffset + sizeof(SegmentCommand64) +
                            static_cast<size_t>(si) * sizeof(Section64);
            Section64 sec{};
            std::memcpy(&sec, hdr.data() + secOff, sizeof(sec));
            uint32_t stype = sec.flags & 0xff;
            bool zerofill = (stype == 0x1 || stype == 0xc || stype == 0x12);
            uint32_t newSecOff = 0;
            if (!zerofill) {
                if (sec.addr < s.vmaddr ||
                    sec.addr - s.vmaddr + sec.size > s.vmsize) {
                    return std::unexpected(std::format(
                        "section {}.{} outside segment", s.name,
                        fixedName(sec.sectname)));
                }
                uint64_t rel = sec.addr - s.vmaddr;
                newSecOff = static_cast<uint32_t>(o.newFileOff + rel);
            }
            writeLe<uint32_t>(hdr, secOff + offsetof(Section64, offset),
                              newSecOff);
        }
    }

    ExtractResult result;
    result.rebasedPointers = totalRebased;

    // Patch linkedit-referencing load commands.
    for (const auto& c : cmds) {
        size_t p = c.offset;
        if (c.cmd == kLcSegment64) {
            continue;
        }
        if (c.cmd == kLcSymtab) {
            if (c.cmdsize < 24) {
                return std::unexpected("short LC_SYMTAB");
            }
            uint32_t oldSymOff = readLe<uint32_t>(hdr, p + 8);
            uint32_t nsyms = readLe<uint32_t>(hdr, p + 12);
            uint32_t oldStrOff = readLe<uint32_t>(hdr, p + 16);
            uint32_t oldStrSize = readLe<uint32_t>(hdr, p + 20);
            dbg(1, "  symtab: symoff 0x{:x} nsyms {} stroff 0x{:x} "
                   "strsize 0x{:x}",
                oldSymOff, nsyms, oldStrOff, oldStrSize);
            if (nsyms == 0 || oldStrSize == 0) {
                // Nothing to copy; zero table offsets so no stale cache
                // offsets remain.
                writeLe<uint32_t>(hdr, p + 8, 0);
                writeLe<uint32_t>(hdr, p + 12, nsyms);
                writeLe<uint32_t>(hdr, p + 16, 0);
                writeLe<uint32_t>(hdr, p + 20, 0);
                continue;
            }
            uint64_t symVm =
                linkedit->vmaddr + (oldSymOff - linkedit->fileoff);
            auto nlist = readVm(symVm, static_cast<uint64_t>(nsyms) * 16);
            if (!nlist) {
                return std::unexpected("symtab: " + nlist.error());
            }
            uint64_t strVm =
                linkedit->vmaddr + (oldStrOff - linkedit->fileoff);
            auto oldStr = readVm(strVm, oldStrSize);
            if (!oldStr) {
                return std::unexpected("strtab: " + oldStr.error());
            }
            auto newStr = rebuildSymtab(*nlist, nsyms, *oldStr);
            if (!newStr) {
                return std::unexpected(newStr.error());
            }
            uint32_t newSymOff = lb.addBytes(*nlist, 8);
            uint32_t newStrOff = lb.addBytes(*newStr, 8);
            writeLe<uint32_t>(hdr, p + 8, newSymOff);
            writeLe<uint32_t>(hdr, p + 16, newStrOff);
            writeLe<uint32_t>(hdr, p + 20,
                              static_cast<uint32_t>(newStr->size()));
            result.symtabSymbols = nsyms;
            result.strtabBytes = newStr->size();
            dbg(1, "  symtab rebuilt: nlist -> out 0x{:x}, strtab {} -> {} "
                   "bytes -> out 0x{:x}",
                newSymOff, oldStr->size(), newStr->size(), newStrOff);
        } else if (c.cmd == kLcDysymtab) {
            if (c.cmdsize < 80) {
                return std::unexpected("short LC_DYSYMTAB");
            }
            struct TableField {
                size_t offField;
                size_t countField;
                uint64_t elemSize;
                const char* name;
            };
            const TableField fields[] = {
                {32, 36, 8, "toc"},       {40, 44, 56, "modtab"},
                {48, 52, 4, "extrefsym"}, {56, 60, 4, "indirectsym"},
                {64, 68, 8, "extrel"},    {72, 76, 8, "locrel"},
            };
            for (const auto& f : fields) {
                uint32_t off = readLe<uint32_t>(hdr, p + f.offField);
                uint32_t cnt = readLe<uint32_t>(hdr, p + f.countField);
                if (cnt == 0 || off == 0) {
                    // Normalize empty tables so no stale cache offsets remain.
                    if (cnt == 0) {
                        writeLe<uint32_t>(hdr, p + f.offField, 0);
                    }
                    continue;
                }
                auto newOff = lb.addChunk(
                    off, static_cast<uint64_t>(cnt) * f.elemSize, 8);
                if (!newOff) {
                    return std::unexpected(
                        std::format("dysymtab {}: {}", f.name, newOff.error()));
                }
                writeLe<uint32_t>(hdr, p + f.offField, *newOff);
                dbg(1, "  dysymtab {} off 0x{:x} count {} -> out 0x{:x}",
                    f.name, off, cnt, *newOff);
            }
        } else if (c.cmd == kLcDyldInfo || c.cmd == kLcDyldInfoOnly) {
            if (c.cmdsize < 48) {
                return std::unexpected("short LC_DYLD_INFO");
            }
            static const char* names[5] = {"rebase", "bind", "weak_bind",
                                           "lazy_bind", "export"};
            for (size_t k = 0; k < 5; ++k) {
                uint32_t off = readLe<uint32_t>(hdr, p + 8 + k * 8);
                uint32_t size = readLe<uint32_t>(hdr, p + 12 + k * 8);
                if (size == 0 || off == 0) {
                    writeLe<uint32_t>(hdr, p + 8 + k * 8, 0);
                    writeLe<uint32_t>(hdr, p + 12 + k * 8, 0);
                    continue;
                }
                auto newOff = lb.addChunk(off, size, 8);
                if (!newOff) {
                    return std::unexpected(std::format("dyld_info {}: {}",
                                                       names[k],
                                                       newOff.error()));
                }
                writeLe<uint32_t>(hdr, p + 8 + k * 8, *newOff);
                dbg(1, "  dyld_info {} off 0x{:x} size 0x{:x} -> out 0x{:x}",
                    names[k], off, size, *newOff);
            }
        } else if (c.cmd == kLcCodeSignature || c.cmd == kLcSegmentSplit ||
                   c.cmd == kLcFunctionStarts || c.cmd == kLcDataInCode ||
                   c.cmd == kLcDylibCodeSign || c.cmd == kLcLinkerOptHint ||
                   c.cmd == kLcExportsTrie || c.cmd == kLcChainedFixups ||
                   c.cmd == kLcAtomInfo) {
            if (c.cmdsize < sizeof(LinkeditDataCommand)) {
                return std::unexpected("short linkedit_data_command");
            }
            uint32_t off = readLe<uint32_t>(hdr, p + 8);
            uint32_t size = readLe<uint32_t>(hdr, p + 12);
            if (size == 0 || off == 0) {
                // Zero-sized linkedit blobs still carry a cache file offset
                // that would be out of range in the standalone file.
                writeLe<uint32_t>(hdr, p + 8, 0);
                writeLe<uint32_t>(hdr, p + 12, 0);
                continue;
            }
            auto newOff = lb.addChunk(off, size, 8);
            if (!newOff) {
                return std::unexpected(std::format(
                    "linkedit cmd 0x{:x}: {}", c.cmd, newOff.error()));
            }
            writeLe<uint32_t>(hdr, p + 8, *newOff);
            dbg(1, "  linkedit cmd 0x{:x} off 0x{:x} size 0x{:x} -> out "
                   "0x{:x}",
                c.cmd, off, size, *newOff);
        } else if (c.cmd == kLcNote) {
            if (c.cmdsize < 40) {
                return std::unexpected("short LC_NOTE");
            }
            uint64_t off = readLe<uint64_t>(hdr, p + 24);
            uint64_t size = readLe<uint64_t>(hdr, p + 32);
            if (size == 0) {
                writeLe<uint64_t>(hdr, p + 24, 0);
                writeLe<uint64_t>(hdr, p + 32, 0);
                continue;
            }
            auto newOff = lb.addChunk(off, size, 8);
            if (!newOff) {
                return std::unexpected(
                    std::format("LC_NOTE: {}", newOff.error()));
            }
            writeLe<uint64_t>(hdr, p + 24, *newOff);
        }
    }

    // Patch __LINKEDIT segment command itself (after the blob is complete).
    uint64_t newLinkeditSize = lb.blob.size();
    {
        const ParsedSegment& s = *linkedit;
        writeLe<uint64_t>(hdr,
                          s.cmdOffset + offsetof(SegmentCommand64, fileoff),
                          newLinkeditOff);
        writeLe<uint64_t>(hdr,
                          s.cmdOffset + offsetof(SegmentCommand64, filesize),
                          newLinkeditSize);
        writeLe<uint64_t>(hdr,
                          s.cmdOffset + offsetof(SegmentCommand64, vmsize),
                          alignUp(newLinkeditSize, kPageAlign));
    }

    // Write output file: ftruncate then pwrite segments, header and linkedit.
    ::unlink(outPath.c_str());
    int outFd = ::open(outPath.c_str(),
                       O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (outFd < 0) {
        return std::unexpected("cannot create " + outPath + ": " +
                               errnoString());
    }
    auto pwriteAll = [&](uint64_t off, const uint8_t* data,
                         size_t size) -> bool {
        size_t done = 0;
        while (done < size) {
            ssize_t n = ::pwrite(outFd, data + done, size - done,
                                 static_cast<off_t>(off + done));
            if (n < 0) {
                if (errno == EINTR) {
                    continue;
                }
                return false;
            }
            done += static_cast<size_t>(n);
        }
        return true;
    };
    uint64_t totalSize = newLinkeditOff + newLinkeditSize;
    bool ok = ::ftruncate(outFd, static_cast<off_t>(totalSize)) == 0;
    for (const auto& o : outs) {
        if (!ok) {
            break;
        }
        ok = pwriteAll(o.newFileOff, o.data.data(), o.data.size());
    }
    if (ok) {
        ok = pwriteAll(0, hdr.data(), hdr.size());
    }
    if (ok) {
        ok = pwriteAll(newLinkeditOff, lb.blob.data(), lb.blob.size());
    }
    ::close(outFd);
    if (!ok) {
        return std::unexpected("failed writing output " + outPath);
    }

    result.outputSize = totalSize;
    result.linkeditChunks = lb.chunks;
    return result;
}

}  // namespace dsc
