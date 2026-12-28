// SPDX-License-Identifier: MIT
//
// Dyld shared cache file access, VM-address mapping and image table parsing.

#include "cache.hpp"

#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

#include <array>

namespace dsc {

// ---------------------------------------------------------------------------
// CacheFile
// ---------------------------------------------------------------------------

CacheFile::~CacheFile() {
    if (fd >= 0) {
        ::close(fd);
    }
}

bool CacheFile::readAt(uint64_t off, std::span<uint8_t> out) const {
    size_t done = 0;
    while (done < out.size()) {
        ssize_t n = ::pread(fd, out.data() + done, out.size() - done,
                            static_cast<off_t>(off + done));
        if (n < 0) {
            if (errno == EINTR) {
                continue;
            }
            return false;
        }
        if (n == 0) {
            return false;
        }
        done += static_cast<size_t>(n);
    }
    return true;
}

std::expected<void, std::string> CacheFile::open(std::string p) {
    path = std::move(p);
    fd = ::open(path.c_str(), O_RDONLY | O_CLOEXEC);
    if (fd < 0) {
        return std::unexpected("cannot open " + path + ": " + errnoString());
    }
    struct stat st{};
    if (::fstat(fd, &st) != 0) {
        return std::unexpected("fstat " + path + ": " + errnoString());
    }
    fileSize = static_cast<uint64_t>(st.st_size);
    if (fileSize < sizeof(DyldCacheHeader)) {
        return std::unexpected("file too small for cache header: " + path);
    }
    if (!readStruct(0, header)) {
        return std::unexpected("short read of cache header: " + path);
    }
    if (std::memcmp(header.magic, "dyld_v1", 7) != 0) {
        return std::unexpected("bad dyld cache magic in " + path);
    }
    mappings.resize(header.mappingCount);
    if (!header.mappingCount ||
        header.mappingOffset + mappings.size() * sizeof(DyldCacheMapping) >
            fileSize ||
        !readAt(header.mappingOffset,
                std::span<uint8_t>(reinterpret_cast<uint8_t*>(mappings.data()),
                                   mappings.size() *
                                       sizeof(DyldCacheMapping)))) {
        return std::unexpected("cannot read mapping table in " + path);
    }
    if (header.mappingWithSlideCount) {
        slideMappings.resize(header.mappingWithSlideCount);
        if (!readAt(header.mappingWithSlideOffset,
                    std::span<uint8_t>(reinterpret_cast<uint8_t*>(
                                           slideMappings.data()),
                                       slideMappings.size() *
                                           sizeof(DyldCacheMappingWithSlide)))) {
            return std::unexpected("cannot read mapping-with-slide table in " +
                                   path);
        }
    }
    dbg(1, "opened {} ({} bytes, {} mappings, {} slid mappings)", path,
        fileSize, mappings.size(), slideMappings.size());
    return {};
}

std::optional<std::span<const uint8_t>> CacheFile::slideInfoFor(
    const DyldCacheMappingWithSlide& mw) {
    if (!mw.slideInfoFileOffset || !mw.slideInfoFileSize) {
        return std::nullopt;
    }
    auto it = slideInfoCache.find(mw.slideInfoFileOffset);
    if (it == slideInfoCache.end()) {
        std::vector<uint8_t> raw(static_cast<size_t>(mw.slideInfoFileSize));
        if (!readAt(mw.slideInfoFileOffset, raw)) {
            return std::nullopt;
        }
        it = slideInfoCache.emplace(mw.slideInfoFileOffset, std::move(raw))
                 .first;
    }
    return std::span<const uint8_t>(it->second.data(), it->second.size());
}

// ---------------------------------------------------------------------------
// Global cache set and VM reads
// ---------------------------------------------------------------------------

std::vector<std::unique_ptr<CacheFile>>& allCaches() {
    static std::vector<std::unique_ptr<CacheFile>> caches;
    return caches;
}

Located locateVm(uint64_t addr) {
    for (auto& cachePtr : allCaches()) {
        CacheFile& cache = *cachePtr;
        for (const auto& m : cache.mappings) {
            if (addr >= m.address && addr < m.address + m.size) {
                return {&cache, &m};
            }
        }
    }
    return {};
}

std::expected<std::vector<uint8_t>, std::string> readVm(uint64_t addr,
                                                        uint64_t size) {
    std::vector<uint8_t> out;
    out.reserve(static_cast<size_t>(size));
    uint64_t remaining = size;
    uint64_t cur = addr;
    while (remaining > 0) {
        Located loc = locateVm(cur);
        if (!loc.mapping) {
            return std::unexpected(
                std::format("no mapping for vm 0x{:x}", cur));
        }
        uint64_t within = cur - loc.mapping->address;
        uint64_t avail = loc.mapping->size - within;
        uint64_t chunk = std::min(remaining, avail);
        size_t oldSize = out.size();
        out.resize(oldSize + static_cast<size_t>(chunk));
        if (!loc.cache->readAt(
                loc.mapping->fileOffset + within,
                std::span<uint8_t>(out.data() + oldSize,
                                   static_cast<size_t>(chunk)))) {
            return std::unexpected(
                std::format("short read at vm 0x{:x} (file {})", cur,
                            loc.cache->path));
        }
        cur += chunk;
        remaining -= chunk;
    }
    return out;
}

std::optional<std::string> readCStringFromFile(const CacheFile& cache,
                                               uint64_t off, size_t maxLen) {
    // Read in chunks: the cache is often on FUSE, where byte-at-a-time
    // preads are prohibitively slow.
    std::string result;
    result.reserve(64);
    std::array<uint8_t, 256> buf{};
    size_t total = 0;
    while (total < maxLen) {
        size_t want = std::min(buf.size(), maxLen - total);
        if (!cache.readAt(off + total, std::span<uint8_t>(buf.data(), want))) {
            return std::nullopt;
        }
        for (size_t i = 0; i < want; ++i) {
            if (buf[i] == 0) {
                return result;
            }
            result.push_back(static_cast<char>(buf[i]));
        }
        total += want;
    }
    return result;
}

// ---------------------------------------------------------------------------
// Image table
// ---------------------------------------------------------------------------

std::expected<std::vector<ImageEntry>, std::string> listImages(
    CacheFile& mainCache) {
    const uint64_t count = mainCache.header.imagesTextCount;
    // Read the whole image-text table in one request: on FUSE-backed images
    // per-entry preads are very slow.
    std::vector<DyldCacheImageTextInfo> infos(static_cast<size_t>(count));
    if (count &&
        !mainCache.readAt(mainCache.header.imagesTextOffset,
                          std::span<uint8_t>(
                              reinterpret_cast<uint8_t*>(infos.data()),
                              infos.size() * sizeof(DyldCacheImageTextInfo)))) {
        return std::unexpected("cannot read image-text table");
    }
    uint64_t minPath = UINT64_MAX;
    uint64_t maxPath = 0;
    for (const auto& info : infos) {
        minPath = std::min<uint64_t>(minPath, info.pathOffset);
        maxPath = std::max<uint64_t>(maxPath, info.pathOffset);
    }
    // Read the path-string region in one go when it is reasonably compact
    // (true for this cache: all paths fit in a few hundred KB).
    std::vector<uint8_t> pathBlob;
    uint64_t pathBlobBase = 0;
    if (count && maxPath - minPath <= 16 * 1024 * 1024) {
        pathBlobBase = minPath;
        uint64_t end = std::min<uint64_t>(mainCache.fileSize,
                                          maxPath + 4096);
        if (end > minPath) {
            pathBlob.resize(static_cast<size_t>(end - minPath));
            if (!mainCache.readAt(pathBlobBase, pathBlob)) {
                return std::unexpected("cannot read image path table");
            }
        }
    }
    auto resolvePath = [&](uint64_t off) -> std::optional<std::string> {
        if (!pathBlob.empty() && off >= pathBlobBase &&
            off < pathBlobBase + pathBlob.size()) {
            const uint8_t* begin = pathBlob.data() + (off - pathBlobBase);
            size_t maxLen = pathBlob.size() - (off - pathBlobBase);
            const void* nul = std::memchr(begin, 0, maxLen);
            if (!nul) {
                return std::nullopt;
            }
            return std::string(reinterpret_cast<const char*>(begin),
                               static_cast<const uint8_t*>(nul) - begin);
        }
        return readCStringFromFile(mainCache, off);
    };

    std::vector<ImageEntry> images;
    images.reserve(static_cast<size_t>(count));
    for (uint64_t i = 0; i < count; ++i) {
        const auto& info = infos[static_cast<size_t>(i)];
        auto path = resolvePath(info.pathOffset);
        if (!path) {
            return std::unexpected(std::format(
                "cannot read path for image {} at file offset 0x{:x}", i,
                info.pathOffset));
        }
        images.push_back(
            {info.loadAddress, info.textSegmentSize, std::move(*path)});
    }
    dbg(1, "loaded {} images from image table", images.size());
    return images;
}

// ---------------------------------------------------------------------------
// Opening main cache + subcaches
// ---------------------------------------------------------------------------

std::expected<CacheFile*, std::string> openCacheAndSubcaches(
    const std::string& mainPath) {
    auto mainFile = std::make_unique<CacheFile>();
    if (auto r = mainFile->open(mainPath); !r) {
        return std::unexpected(r.error());
    }
    allCaches().push_back(std::move(mainFile));
    CacheFile* mainPtr = allCaches().back().get();

    std::vector<DyldSubCacheEntry> subs(mainPtr->header.subCacheArrayCount);
    if (!subs.empty()) {
        if (mainPtr->header.subCacheArrayOffset +
                    subs.size() * sizeof(DyldSubCacheEntry) >
                mainPtr->fileSize ||
            !mainPtr->readAt(mainPtr->header.subCacheArrayOffset,
                             std::span<uint8_t>(reinterpret_cast<uint8_t*>(
                                                    subs.data()),
                                                subs.size() *
                                                    sizeof(DyldSubCacheEntry)))) {
            return std::unexpected("cannot read subcache array");
        }
    }
    for (size_t i = 0; i < subs.size(); ++i) {
        std::string suffix = fixedName(subs[i].fileSuffix);
        std::string subPath =
            suffix.empty() ? mainPath + std::format(".{:02}", i + 1)
                           : mainPath + suffix;
        auto sub = std::make_unique<CacheFile>();
        if (auto r = sub->open(subPath); !r) {
            return std::unexpected("subcache: " + r.error());
        }
        dbg(1, "  subcache {} (vm offset 0x{:x})", suffix,
            subs[i].cacheVMOffset);
        allCaches().push_back(std::move(sub));
    }
    return mainPtr;
}

}  // namespace dsc
