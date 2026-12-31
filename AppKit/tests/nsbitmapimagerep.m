// SPDX-License-Identifier: MIT
// Exercise validated bitmap allocation and property storage.
#import <AppKit/NSImageRep.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc]
        initWithBitmapDataPlanes:NULL pixelsWide:3 pixelsHigh:2
        bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
        colorSpaceName:@"NSCalibratedRGBColorSpace" bytesPerRow:12 bitsPerPixel:32];
    if (rep == nil || rep.bitmapData == NULL || rep.bytesPerRow != 12 ||
        rep.pixelsWide != 3 || rep.pixelsHigh != 2 || !rep.hasAlpha)
        return 1;
    [rep setProperty:@"compression" withValue:@(1)];
    if ([[rep valueForProperty:@"compression"] integerValue] != 1)
        return 2;
    if ([[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
        pixelsWide:0 pixelsHigh:2 bitsPerSample:8 samplesPerPixel:4
        hasAlpha:YES isPlanar:NO colorSpaceName:@"rgb" bytesPerRow:12
        bitsPerPixel:32] != nil)
        return 3;
    return 0;
}
