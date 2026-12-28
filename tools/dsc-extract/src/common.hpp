// SPDX-License-Identifier: MIT
//
// Shared constants, on-disk format structures and small helpers for
// dsc_extract (Apple dyld shared cache extractor).
//
// Format references:
//   * Apple open source dyld, include/mach-o/dyld_cache_format.h
//     (https://github.com/apple-oss-distributions/dyld) — cache/mapping/
//     slide-info structure layouts.
//   * Mach-O loader definitions (mach-o/loader.h, mach-o/nlist.h) and
//     mach-o/fixup-chains.h for load-command and chained-fixup constants.
//   * blacktop/ipsw dyld package and Apple's dsc_extractor were consulted for
//     the general extraction strategy (not copied).

#pragma once

#include <algorithm>
#include <bit>
#include <cerrno>
#include <cstddef>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <format>
#include <print>
#include <span>
#include <string>

namespace dsc {

// ---------------------------------------------------------------------------
// Debug logging (enabled by DSC_EXTRACT_DEBUG=1|2)
// ---------------------------------------------------------------------------

inline int g_debugLevel = 0;

inline void debugInit() {
    if (const char* env = std::getenv("DSC_EXTRACT_DEBUG")) {
        g_debugLevel = std::atoi(env);
    }
}

template <typename... Args>
void dbg(int level, std::format_string<Args...> fmt, Args&&... args) {
    if (g_debugLevel >= level) {
        std::println(stderr, "[dsc_extract:{}] {}", level,
                     std::format(fmt, std::forward<Args>(args)...));
    }
}

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

// Page alignment used when laying out extracted segments.
inline constexpr uint32_t kPageAlign = 0x4000;

// Mach-O load command ids used here.
inline constexpr uint32_t kLcSegment64      = 0x19;
inline constexpr uint32_t kLcSymtab         = 0x2;
inline constexpr uint32_t kLcDysymtab       = 0xb;
inline constexpr uint32_t kLcCodeSignature  = 0x1d;
inline constexpr uint32_t kLcSegmentSplit   = 0x1e;
inline constexpr uint32_t kLcDyldInfo       = 0x22;
inline constexpr uint32_t kLcFunctionStarts = 0x26;
inline constexpr uint32_t kLcDataInCode     = 0x29;
inline constexpr uint32_t kLcDylibCodeSign  = 0x2b;
inline constexpr uint32_t kLcLinkerOptHint  = 0x2e;
inline constexpr uint32_t kLcNote           = 0x31;
inline constexpr uint32_t kLcAtomInfo       = 0x36;
inline constexpr uint32_t kLcDyldInfoOnly   = 0x80000022;
inline constexpr uint32_t kLcExportsTrie    = 0x80000033;
inline constexpr uint32_t kLcChainedFixups  = 0x80000034;

// ---------------------------------------------------------------------------
// dyld shared cache on-disk structures (subset actually used)
// ---------------------------------------------------------------------------

struct DyldCacheHeader {
    char magic[16];
    uint32_t mappingOffset;
    uint32_t mappingCount;
    uint32_t imagesOffsetOld;
    uint32_t imagesCountOld;
    uint64_t dyldBaseAddress;
    uint64_t codeSignatureOffset;
    uint64_t codeSignatureSize;
    uint64_t slideInfoOffsetUnused;
    uint64_t slideInfoSizeUnused;
    uint64_t localSymbolsOffset;
    uint64_t localSymbolsSize;
    uint8_t uuid[16];
    uint64_t cacheType;
    uint32_t branchPoolsOffset;
    uint32_t branchPoolsCount;
    uint64_t dyldInCacheMH;
    uint64_t dyldInCacheEntry;
    uint64_t imagesTextOffset;
    uint64_t imagesTextCount;
    uint64_t patchInfoAddr;
    uint64_t patchInfoSize;
    uint64_t otherImageGroupAddrUnused;
    uint64_t otherImageGroupSizeUnused;
    uint64_t progClosuresAddr;
    uint64_t progClosuresSize;
    uint64_t progClosuresTrieAddr;
    uint64_t progClosuresTrieSize;
    uint32_t platform;
    uint32_t formatVersionFlags;
    uint64_t sharedRegionStart;
    uint64_t sharedRegionSize;
    uint64_t maxSlide;
    uint64_t dylibsImageArrayAddr;
    uint64_t dylibsImageArraySize;
    uint64_t dylibsTrieAddr;
    uint64_t dylibsTrieSize;
    uint64_t otherImageArrayAddr;
    uint64_t otherImageArraySize;
    uint64_t otherTrieAddr;
    uint64_t otherTrieSize;
    uint32_t mappingWithSlideOffset;
    uint32_t mappingWithSlideCount;
    uint64_t dylibsPBLStateArrayAddrUnused;
    uint64_t dylibsPBLSetAddr;
    uint64_t programsPBLSetPoolAddr;
    uint64_t programsPBLSetPoolSize;
    uint64_t programTrieAddr;
    uint32_t programTrieSize;
    uint32_t osVersion;
    uint32_t altPlatform;
    uint32_t altOsVersion;
    uint64_t swiftOptsOffset;
    uint64_t swiftOptsSize;
    uint32_t subCacheArrayOffset;
    uint32_t subCacheArrayCount;
    uint8_t symbolFileUUID[16];
    uint64_t rosettaReadOnlyAddr;
    uint64_t rosettaReadOnlySize;
    uint64_t rosettaReadWriteAddr;
    uint64_t rosettaReadWriteSize;
    uint32_t imagesOffset;
    uint32_t imagesCount;
    uint32_t cacheSubType;
    uint32_t pad0;
    uint64_t objcOptsOffset;
    uint64_t objcOptsSize;
    uint64_t cacheAtlasOffset;
    uint64_t cacheAtlasSize;
    uint64_t dynamicDataOffset;
    uint64_t dynamicDataMaxSize;
    uint32_t tproMappingsOffset;
    uint32_t tproMappingsCount;
    uint64_t functionVariantInfoAddr;
    uint64_t functionVariantInfoSize;
    uint64_t prewarmingDataOffset;
    uint64_t prewarmingDataSize;
};
static_assert(sizeof(DyldCacheHeader) == 0x228, "dyld_cache_header layout");
static_assert(offsetof(DyldCacheHeader, imagesTextOffset) == 0x88);
static_assert(offsetof(DyldCacheHeader, subCacheArrayOffset) == 0x188);
static_assert(offsetof(DyldCacheHeader, imagesOffset) == 0x1c0);
static_assert(offsetof(DyldCacheHeader, mappingWithSlideOffset) == 0x138);

struct DyldCacheMapping {
    uint64_t address;
    uint64_t size;
    uint64_t fileOffset;
    uint32_t maxProt;
    uint32_t initProt;
};
static_assert(sizeof(DyldCacheMapping) == 32);

struct DyldCacheMappingWithSlide {
    uint64_t address;
    uint64_t size;
    uint64_t fileOffset;
    uint64_t slideInfoFileOffset;
    uint64_t slideInfoFileSize;
    uint64_t flags;
    uint32_t maxProt;
    uint32_t initProt;
};
static_assert(sizeof(DyldCacheMappingWithSlide) == 56);

struct DyldCacheImageTextInfo {
    uint8_t uuid[16];
    uint64_t loadAddress;
    uint32_t textSegmentSize;
    uint32_t pathOffset;
};
static_assert(sizeof(DyldCacheImageTextInfo) == 32);

struct DyldSubCacheEntry {
    uint8_t uuid[16];
    uint64_t cacheVMOffset;
    char fileSuffix[32];
};
static_assert(sizeof(DyldSubCacheEntry) == 56);

struct DyldCacheSlideInfo2 {
    uint32_t version;
    uint32_t pageSize;
    uint32_t pageStartsOffset;
    uint32_t pageStartsCount;
    uint32_t pageExtrasOffset;
    uint32_t pageExtrasCount;
    uint64_t deltaMask;
    uint64_t valueAdd;
};
static_assert(sizeof(DyldCacheSlideInfo2) == 40);

// ---------------------------------------------------------------------------
// Mach-O structures (subset actually used)
// ---------------------------------------------------------------------------

struct MachHeader64 {
    uint32_t magic;
    uint32_t cputype;
    uint32_t cpusubtype;
    uint32_t filetype;
    uint32_t ncmds;
    uint32_t sizeofcmds;
    uint32_t flags;
    uint32_t reserved;
};
static_assert(sizeof(MachHeader64) == 32);

struct SegmentCommand64 {
    uint32_t cmd;
    uint32_t cmdsize;
    char segname[16];
    uint64_t vmaddr;
    uint64_t vmsize;
    uint64_t fileoff;
    uint64_t filesize;
    uint32_t maxprot;
    uint32_t initprot;
    uint32_t nsects;
    uint32_t flags;
};
static_assert(sizeof(SegmentCommand64) == 72);
static_assert(offsetof(SegmentCommand64, fileoff) == 40);

struct Section64 {
    char sectname[16];
    char segname[16];
    uint64_t addr;
    uint64_t size;
    uint32_t offset;
    uint32_t align;
    uint32_t reloff;
    uint32_t nreloc;
    uint32_t flags;
    uint32_t reserved1;
    uint32_t reserved2;
    uint32_t reserved3;
};
static_assert(sizeof(Section64) == 80);
static_assert(offsetof(Section64, offset) == 48);

struct LinkeditDataCommand {
    uint32_t cmd;
    uint32_t cmdsize;
    uint32_t dataoff;
    uint32_t datasize;
};
static_assert(sizeof(LinkeditDataCommand) == 16);

// ---------------------------------------------------------------------------
// Small helpers
// ---------------------------------------------------------------------------

template <typename T>
T readLe(std::span<const uint8_t> data, size_t off) {
    T value{};
    std::memcpy(&value, data.data() + off, sizeof(T));
    return value;
}

template <typename T>
void writeLe(std::span<uint8_t> data, size_t off, T value) {
    std::memcpy(data.data() + off, &value, sizeof(T));
}

inline uint64_t alignUp(uint64_t value, uint64_t align) {
    return (value + align - 1) & ~(align - 1);
}

template <size_t N>
std::string fixedName(const char (&name)[N]) {
    size_t len = 0;
    while (len < N && name[len] != '\0') {
        ++len;
    }
    return std::string(name, len);
}

inline std::string errnoString() {
    return std::string(std::strerror(errno));
}

}  // namespace dsc
