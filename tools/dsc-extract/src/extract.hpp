// SPDX-License-Identifier: MIT
//
// Reconstructs a standalone Mach-O from an image stored in a dyld shared
// cache.

#pragma once

#include <expected>
#include <string>

#include "cache.hpp"

namespace dsc {

struct ExtractResult {
    uint64_t outputSize = 0;
    uint64_t rebasedPointers = 0;
    uint64_t linkeditChunks = 0;
    uint64_t symtabSymbols = 0;
    uint64_t strtabBytes = 0;
};

// Extract `image` from the opened cache set into a standalone Mach-O file at
// `outPath`. Segments keep their original vmaddrs; file offsets and linkedit
// references are rewritten for the compact output layout.
std::expected<ExtractResult, std::string> extractImage(
    CacheFile& mainCache, const ImageEntry& image, const std::string& outPath);

}  // namespace dsc
