// SPDX-License-Identifier: MIT
//
// Dyld shared cache file access, VM-address mapping and image table parsing.

#pragma once

#include <expected>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <unordered_map>
#include <vector>

#include "common.hpp"

namespace dsc {

// One cache file (main cache or a subcache) with its mapping tables.
struct CacheFile {
    std::string path;
    int fd = -1;
    uint64_t fileSize = 0;
    DyldCacheHeader header{};
    std::vector<DyldCacheMapping> mappings;
    std::vector<DyldCacheMappingWithSlide> slideMappings;
    // Cached slide info blobs keyed by slideInfoFileOffset.
    std::unordered_map<uint64_t, std::vector<uint8_t>> slideInfoCache;

    CacheFile() = default;
    CacheFile(const CacheFile&) = delete;
    CacheFile& operator=(const CacheFile&) = delete;
    ~CacheFile();

    bool readAt(uint64_t off, std::span<uint8_t> out) const;

    template <typename T>
    bool readStruct(uint64_t off, T& out) const {
        return readAt(off, std::span<uint8_t>(
                               reinterpret_cast<uint8_t*>(&out), sizeof(T)));
    }

    std::expected<void, std::string> open(std::string p);

    // Returns cached slide-info bytes for a mapping, or nullopt.
    std::optional<std::span<const uint8_t>> slideInfoFor(
        const DyldCacheMappingWithSlide& mw);
};

// Opened cache files (main first, then subcaches). Stable pointers.
std::vector<std::unique_ptr<CacheFile>>& allCaches();

struct Located {
    CacheFile* cache = nullptr;
    const DyldCacheMapping* mapping = nullptr;
};

// Find the cache/file mapping that contains a VM address.
Located locateVm(uint64_t addr);

// Read `size` bytes at VM address `addr` across one or more mappings/caches.
std::expected<std::vector<uint8_t>, std::string> readVm(uint64_t addr,
                                                        uint64_t size);

// Read a NUL-terminated string at a raw file offset.
std::optional<std::string> readCStringFromFile(const CacheFile& cache,
                                               uint64_t off,
                                               size_t maxLen = 4096);

// An image listed in the cache's image-text table.
struct ImageEntry {
    uint64_t loadAddress = 0;
    uint32_t textSegmentSize = 0;
    std::string path;
};

std::expected<std::vector<ImageEntry>, std::string> listImages(
    CacheFile& mainCache);

// Open the main cache and every subcache listed in its header.
std::expected<CacheFile*, std::string> openCacheAndSubcaches(
    const std::string& mainPath);

}  // namespace dsc
