// SPDX-License-Identifier: MIT
//
// dyld shared cache slide-info v2 rebase chain processing.

#pragma once

#include <expected>
#include <string>
#include <vector>

#include "cache.hpp"

namespace dsc {

// Apply slide-info v2 rebase chains to `buf` (contents of the segment at VM
// `segVm`). Slide is resolved as 0, so each rebased pointer becomes its
// unslid absolute vmaddr. Returns the number of pointers rewritten in `buf`.
std::expected<uint64_t, std::string> applySlideInfo(CacheFile& cache,
                                                    std::vector<uint8_t>& buf,
                                                    uint64_t segVm,
                                                    uint64_t segSize);

}  // namespace dsc
