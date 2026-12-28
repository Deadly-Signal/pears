// SPDX-License-Identifier: MIT
//
// dsc_extract — CLI entry point for the lightweight dyld shared cache
// extractor. See common.hpp for format references and extract.cpp for the
// extraction strategy.

#include <cstdio>
#include <string>
#include <vector>

#include "cache.hpp"
#include "common.hpp"
#include "extract.hpp"

namespace {

void printUsage() {
    std::println(stderr,
                 "Usage:\n"
                 "  dsc_extract list <main-cache> [substring]\n"
                 "  dsc_extract extract <main-cache> <image-path> <output>\n"
                 "\n"
                 "Environment:\n"
                 "  DSC_EXTRACT_DEBUG=1|2  enable debug logging\n"
                 "\n"
                 "Example:\n"
                 "  dsc_extract extract \\\n"
                 "    dyld_shared_cache_x86_64h \\\n"
                 "    /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit \\\n"
                 "    AppKit.macho");
}

}  // namespace

int main(int argc, char** argv) {
    dsc::debugInit();
    if (argc < 2) {
        printUsage();
        return 1;
    }
    std::string mode = argv[1];
    if (mode == "-h" || mode == "--help" || mode == "help") {
        printUsage();
        return 0;
    }
    if (mode != "list" && mode != "extract") {
        std::println(stderr, "unknown mode '{}'", mode);
        printUsage();
        return 1;
    }
    if (argc < 3) {
        printUsage();
        return 1;
    }
    auto mainCache = dsc::openCacheAndSubcaches(argv[2]);
    if (!mainCache) {
        std::println(stderr, "error: {}", mainCache.error());
        return 1;
    }
    dsc::CacheFile* cache = *mainCache;

    if (mode == "list") {
        auto images = dsc::listImages(*cache);
        if (!images) {
            std::println(stderr, "error: {}", images.error());
            return 1;
        }
        std::string filter = argc >= 4 ? argv[3] : "";
        size_t shown = 0;
        for (const auto& img : *images) {
            if (!filter.empty() &&
                img.path.find(filter) == std::string::npos) {
                continue;
            }
            std::println("0x{:016x}  {:10}  {}", img.loadAddress,
                         img.textSegmentSize, img.path);
            ++shown;
        }
        dsc::dbg(1, "listed {} of {} images", shown, images->size());
        return 0;
    }

    // extract
    if (argc < 5) {
        printUsage();
        return 1;
    }
    std::string wanted = argv[3];
    std::string outPath = argv[4];
    auto images = dsc::listImages(*cache);
    if (!images) {
        std::println(stderr, "error: {}", images.error());
        return 1;
    }
    const dsc::ImageEntry* match = nullptr;
    std::vector<const dsc::ImageEntry*> candidates;
    for (const auto& img : *images) {
        if (img.path == wanted) {
            match = &img;
            break;
        }
        if (img.path.find(wanted) != std::string::npos) {
            candidates.push_back(&img);
        }
    }
    if (!match) {
        if (candidates.size() == 1) {
            match = candidates[0];
        } else if (candidates.empty()) {
            std::println(stderr, "error: no image matching '{}'", wanted);
            return 1;
        } else {
            std::println(stderr,
                         "error: '{}' matches {} images; be specific:",
                         wanted, candidates.size());
            for (auto* c : candidates) {
                std::println(stderr, "  {}", c->path);
            }
            return 1;
        }
    }
    dsc::dbg(0, "extracting {} -> {}", match->path, outPath);
    auto res = dsc::extractImage(*cache, *match, outPath);
    if (!res) {
        std::println(stderr, "error: {}", res.error());
        return 1;
    }
    std::println("extracted {} ({} bytes, {} linkedit chunks, {} rebased "
                 "pointers, {} symbols) -> {}",
                 match->path, res->outputSize, res->linkeditChunks,
                 res->rebasedPointers, res->symtabSymbols, outPath);
    return 0;
}
