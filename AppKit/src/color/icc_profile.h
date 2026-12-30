// SPDX-License-Identifier: MIT
#pragma once

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

typedef enum PearsICCProfileModel {
    PearsICCProfileModelGray,
    PearsICCProfileModelRGB,
    PearsICCProfileModelCMYK,
} PearsICCProfileModel;

// Validates the ICC header and reports the declared profile extent and model.
// It does not parse profile tags or claim that a color transform is available.
static inline uint32_t pears_icc_profile_read_be32(const uint8_t *bytes)
{
    return ((uint32_t)bytes[0] << 24) |
           ((uint32_t)bytes[1] << 16) |
           ((uint32_t)bytes[2] << 8) |
           (uint32_t)bytes[3];
}

static inline bool pears_icc_profile_inspect(const uint8_t *bytes,
                                             size_t length,
                                             size_t *profile_size,
                                             PearsICCProfileModel *model)
{
    if (bytes == NULL || profile_size == NULL || model == NULL || length < 128)
        return false;

    uint32_t declared_size = pears_icc_profile_read_be32(bytes);
    if (declared_size < 128 || (size_t)declared_size > length ||
        memcmp(bytes + 36, "acsp", 4) != 0)
        return false;

    PearsICCProfileModel decoded_model;
    if (memcmp(bytes + 16, "GRAY", 4) == 0)
        decoded_model = PearsICCProfileModelGray;
    else if (memcmp(bytes + 16, "RGB ", 4) == 0)
        decoded_model = PearsICCProfileModelRGB;
    else if (memcmp(bytes + 16, "CMYK", 4) == 0)
        decoded_model = PearsICCProfileModelCMYK;
    else
        return false;

    if (memcmp(bytes + 20, "XYZ ", 4) != 0 &&
        memcmp(bytes + 20, "Lab ", 4) != 0)
        return false;

    *profile_size = declared_size;
    *model = decoded_model;
    return true;
}
