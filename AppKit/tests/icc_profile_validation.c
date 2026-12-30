// SPDX-License-Identifier: MIT
#include "../src/color/icc_profile.h"

#include <stdio.h>
#include <string.h>

static void write_be32(uint8_t *bytes, uint32_t value)
{
    bytes[0] = (uint8_t)(value >> 24);
    bytes[1] = (uint8_t)(value >> 16);
    bytes[2] = (uint8_t)(value >> 8);
    bytes[3] = (uint8_t)value;
}

static void make_profile(uint8_t *bytes, size_t length,
                         const char model[4], const char pcs[4])
{
    memset(bytes, 0, length);
    write_be32(bytes, (uint32_t)length);
    memcpy(bytes + 16, model, 4);
    memcpy(bytes + 20, pcs, 4);
    memcpy(bytes + 36, "acsp", 4);
}

int main(void)
{
    uint8_t profile[132];
    size_t profile_size = 0;
    PearsICCProfileModel model = PearsICCProfileModelGray;
    make_profile(profile, sizeof(profile), "RGB ", "XYZ ");
    if (!pears_icc_profile_inspect(profile, sizeof(profile), &profile_size,
                                   &model) ||
        profile_size != sizeof(profile) || model != PearsICCProfileModelRGB)
        return 1;

    make_profile(profile, sizeof(profile), "GRAY", "Lab ");
    if (!pears_icc_profile_inspect(profile, sizeof(profile), &profile_size,
                                   &model) || model != PearsICCProfileModelGray)
        return 2;

    make_profile(profile, sizeof(profile), "CMYK", "XYZ ");
    if (!pears_icc_profile_inspect(profile, sizeof(profile), &profile_size,
                                   &model) || model != PearsICCProfileModelCMYK)
        return 3;

    size_t unchanged_size = 91;
    PearsICCProfileModel unchanged_model = PearsICCProfileModelCMYK;
    if (pears_icc_profile_inspect(profile, 127, &unchanged_size,
                                  &unchanged_model) ||
        unchanged_size != 91 || unchanged_model != PearsICCProfileModelCMYK)
        return 4;

    write_be32(profile, 133);
    if (pears_icc_profile_inspect(profile, sizeof(profile), &unchanged_size,
                                  &unchanged_model))
        return 5;
    make_profile(profile, sizeof(profile), "RGB ", "XYZ ");
    profile[36] = 'x';
    if (pears_icc_profile_inspect(profile, sizeof(profile), &unchanged_size,
                                  &unchanged_model))
        return 6;
    make_profile(profile, sizeof(profile), "RGB ", "RGB ");
    if (pears_icc_profile_inspect(profile, sizeof(profile), &unchanged_size,
                                  &unchanged_model))
        return 7;
    make_profile(profile, sizeof(profile), "LAB ", "XYZ ");
    if (pears_icc_profile_inspect(profile, sizeof(profile), &unchanged_size,
                                  &unchanged_model))
        return 8;

    puts("ICC profile header: PASS length, signature, model and PCS validation");
    return 0;
}
