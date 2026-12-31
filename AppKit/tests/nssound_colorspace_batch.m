// SPDX-License-Identifier: MIT
// Sound duration parsers and NSColorSpace private catalog/profile coverage.
#import <AppKit/NSSound.h>
#import <AppKit/NSColorSpace.h>
#import <CoreGraphics/CGColorSpace.h>
#include <stdint.h>
#include <string.h>

@interface NSColorSpace (PrivateIDTest)
- (int)_colorSpaceID;
@end

static void putBE32(unsigned char *bytes, uint32_t value)
{
    bytes[0] = (unsigned char)(value >> 24);
    bytes[1] = (unsigned char)(value >> 16);
    bytes[2] = (unsigned char)(value >> 8);
    bytes[3] = (unsigned char)value;
}

static void putLE32(unsigned char *bytes, uint32_t value)
{
    bytes[0] = (unsigned char)value;
    bytes[1] = (unsigned char)(value >> 8);
    bytes[2] = (unsigned char)(value >> 16);
    bytes[3] = (unsigned char)(value >> 24);
}

int main(void)
{
    unsigned char aiff[54] = { 0 };
    memcpy(aiff, "FORM", 4);
    putBE32(aiff + 4, sizeof(aiff) - 8);
    memcpy(aiff + 8, "AIFFCOMM", 8);
    putBE32(aiff + 16, 18);
    aiff[22] = 0;
    aiff[23] = 100;
    aiff[26] = 0x40;
    aiff[27] = 0x0e;
    aiff[28] = 0xac;
    aiff[29] = 0x44;
    aiff[30] = 0;
    aiff[31] = 0;
    aiff[32] = 0;
    aiff[33] = 0;
    NSSound *aiffSound = [[NSSound alloc] initWithData:
        [NSData dataWithBytes:aiff length:sizeof(aiff)]];
    if (aiffSound == nil || aiffSound.duration < 0.00226 ||
        aiffSound.duration > 0.00228)
        return 1;

    unsigned char wave[48] = { 0 };
    memcpy(wave, "RIFF", 4);
    putLE32(wave + 4, sizeof(wave) - 8);
    memcpy(wave + 8, "WAVEfmt ", 8);
    putLE32(wave + 16, 16);
    wave[20] = 1; wave[22] = 1;
    putLE32(wave + 24, 8000);
    putLE32(wave + 28, 8000);
    wave[32] = 1; wave[34] = 8;
    memcpy(wave + 36, "data", 4);
    putLE32(wave + 40, 8);
    NSSound *waveSound = [[NSSound alloc] initWithData:
        [NSData dataWithBytes:wave length:sizeof(wave)]];
    if (waveSound == nil || waveSound.duration < 0.00099 ||
        waveSound.duration > 0.00101)
        return 2;

    for (int identifier = 1; identifier <= 17; ++identifier) {
        NSColorSpace *space = [NSColorSpace specialColorSpaceWithID:identifier];
        if (space == nil || [space _colorSpaceID] != identifier)
            return 3;
        NSData *profile = space.ICCProfileData;
        if (profile != nil &&
            [[NSColorSpace alloc] initWithICCProfileData:profile] == nil)
            return 4;
    }
    if ([NSColorSpace specialColorSpaceWithID:0] != nil ||
        [NSColorSpace specialColorSpaceWithID:18] != nil)
        return 5;
    return 0;
}
