// SPDX-License-Identifier: MIT
#import <AppKit/NSColorGamut.h>
#import <AppKit/NSPasteboardImageProperties.h>

int main(void)
{
    NSColorGamut *empty = [NSColorGamut emptyGamut];
    NSColorGamut *infinite = [NSColorGamut infiniteGamut];
    if (!empty.isEmpty || !infinite.isInfinite || empty.volume != 0.0)
        return 1;
    NSPasteboardImageProperties *properties = [[NSPasteboardImageProperties alloc] init];
    properties.pixelSize = NSMakeSize(640, 480);
    properties.resolution = NSMakePoint(72, 72);
    properties.orientation = 1;
    properties.bitsPerPixel = 32;
    properties.hasAlpha = YES;
    if (properties.pixelSize.width != 640 || properties.resolution.x != 72 ||
        properties.orientation != 1 || properties.bitsPerPixel != 32 ||
        !properties.hasAlpha)
        return 2;
    return 0;
}
