// SPDX-License-Identifier: MIT
//
// dyld shared cache slide-info v2 rebase chain processing.
//
// v2 slide info stores a per-page linked list of rebase locations. Each
// pointer keeps its target in valueMask bits plus a delta (in bytes) to the
// next pointer in deltaMask bits. Resolving with slide 0 yields unslid
// absolute vmaddrs.

#include "slide.hpp"

namespace dsc {

std::expected<uint64_t, std::string> applySlideInfo(CacheFile& cache,
                                                    std::vector<uint8_t>& buf,
                                                    uint64_t segVm,
                                                    uint64_t segSize) {
    uint64_t rebased = 0;
    for (const auto& mw : cache.slideMappings) {
        if (mw.slideInfoFileSize < sizeof(DyldCacheSlideInfo2)) {
            continue;
        }
        uint64_t mapBegin = mw.address;
        uint64_t mapEnd = mw.address + mw.size;
        uint64_t segBegin = segVm;
        uint64_t segEnd = segVm + segSize;
        if (segEnd <= mapBegin || segBegin >= mapEnd) {
            continue;
        }
        auto rawOpt = cache.slideInfoFor(mw);
        if (!rawOpt || rawOpt->size() < sizeof(DyldCacheSlideInfo2)) {
            return std::unexpected("cannot read slide info header");
        }
        std::span<const uint8_t> raw = *rawOpt;
        DyldCacheSlideInfo2 info{};
        std::memcpy(&info, raw.data(), sizeof(info));
        if (info.version != 2) {
            return std::unexpected(
                std::format("unsupported slide info version {}", info.version));
        }
        const uint32_t pageSize = info.pageSize;
        const uint64_t deltaMask = info.deltaMask;
        const uint64_t valueMask = ~deltaMask;
        const uint64_t valueAdd = info.valueAdd;
        if (!deltaMask || !pageSize) {
            return std::unexpected("invalid slide info parameters");
        }
        const unsigned trailing = std::countr_zero(deltaMask);
        if (trailing < 2) {
            return std::unexpected("invalid slide info delta mask");
        }
        const unsigned deltaShift = trailing - 2;
        if (info.pageStartsOffset +
                    static_cast<uint64_t>(info.pageStartsCount) * 2 >
                raw.size()) {
            return std::unexpected("slide info page starts out of range");
        }
        std::span<const uint8_t> starts =
            raw.subspan(info.pageStartsOffset,
                        static_cast<size_t>(info.pageStartsCount) * 2);
        std::span<const uint8_t> extras;
        if (info.pageExtrasCount &&
            info.pageExtrasOffset +
                    static_cast<uint64_t>(info.pageExtrasCount) * 2 <=
                raw.size()) {
            extras = raw.subspan(info.pageExtrasOffset,
                                 static_cast<size_t>(info.pageExtrasCount) *
                                     2);
        }

        uint64_t interBegin = std::max(segBegin, mapBegin);
        uint64_t interEnd = std::min(segEnd, mapEnd);
        uint64_t firstPage = (interBegin - mapBegin) / pageSize;
        uint64_t lastPage = (interEnd - mapBegin - 1) / pageSize;
        constexpr uint16_t kAttrNoRebase = 0x4000;
        constexpr uint16_t kAttrExtra = 0x8000;
        constexpr uint16_t kAttrEnd = 0x8000;

        // Walk one rebase chain in a page and rewrite pointers inside `buf`.
        auto processChain =
            [&](uint64_t pageVm, uint64_t pageOff,
                uint64_t pageIndex) -> std::expected<void, std::string> {
            for (;;) {
                if (pageOff + 8 > pageSize) {
                    return std::unexpected(std::format(
                        "rebase chain out of page (page {})", pageIndex));
                }
                uint64_t ptrVm = pageVm + pageOff;
                uint64_t rawValue = 0;
                bool inside = ptrVm >= segBegin && ptrVm + 8 <= segEnd;
                if (inside) {
                    rawValue = readLe<uint64_t>(
                        buf, static_cast<size_t>(ptrVm - segBegin));
                } else {
                    // Pointer in same page but outside our segment; still need
                    // its delta. Read straight from the cache file.
                    uint64_t fileOff = mw.fileOffset + (ptrVm - mapBegin);
                    if (!cache.readAt(
                            fileOff, std::span<uint8_t>(
                                         reinterpret_cast<uint8_t*>(&rawValue),
                                         8))) {
                        return std::unexpected(
                            "cannot read pointer outside segment");
                    }
                }
                uint64_t delta = (rawValue & deltaMask) >> deltaShift;
                uint64_t newValue = rawValue & valueMask;
                if (newValue != 0) {
                    newValue += valueAdd;  // slide == 0
                }
                if (inside) {
                    writeLe<uint64_t>(buf,
                                      static_cast<size_t>(ptrVm - segBegin),
                                      newValue);
                    ++rebased;
                }
                if (delta == 0) {
                    break;
                }
                pageOff += delta;
            }
            return {};
        };

        for (uint64_t page = firstPage; page <= lastPage; ++page) {
            uint16_t start = readLe<uint16_t>(starts, page * 2);
            if (start == kAttrNoRebase) {
                continue;
            }
            uint64_t pageVm = mapBegin + page * pageSize;
            if (start & kAttrExtra) {
                if (extras.empty()) {
                    return std::unexpected("slide info extras missing");
                }
                uint64_t idx = start & 0x3fff;
                for (;;) {
                    if (idx >= info.pageExtrasCount) {
                        return std::unexpected("slide info extras index");
                    }
                    uint16_t entry = readLe<uint16_t>(extras, idx * 2);
                    auto r = processChain(
                        pageVm,
                        static_cast<uint64_t>(entry & 0x7fff) * 4, page);
                    if (!r) {
                        return std::unexpected(r.error());
                    }
                    ++idx;
                    if (entry & kAttrEnd) {
                        break;
                    }
                }
            } else {
                auto r = processChain(
                    pageVm, static_cast<uint64_t>(start) * 4, page);
                if (!r) {
                    return std::unexpected(r.error());
                }
            }
        }
    }
    return rebased;
}

}  // namespace dsc
