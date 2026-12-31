// SPDX-License-Identifier: MIT
// Exercise NSImageRep's geometry and public bitmap representation integration.
#import <AppKit/NSImage.h>
#import <AppKit/NSImageRep.h>
#import <Foundation/NSData.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSData *png = [[NSData alloc] initWithBase64EncodedString:
        @"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYPj/HwADAgH/5ncLrgAAAABJRU5ErkJggg=="
        options:0];
    NSArray *reps = [NSImageRep imageRepsWithData:png];
    if (reps.count != 1 || ![reps[0] isKindOfClass:[NSBitmapImageRep class]])
        return 1;
    NSBitmapImageRep *rep = reps[0];
    if (rep.pixelsWide != 1 || rep.pixelsHigh != 1 || rep.bitmapData == NULL ||
        rep.bytesPerRow < 4 || rep.samplesPerPixel < 3)
        return 2;
    NSImage *image = [[NSImage alloc] initWithData:png];
    if (image == nil || image.representations.count != 1 ||
        ![image.representations[0] isKindOfClass:[NSBitmapImageRep class]])
        return 3;
    CGImageRef cgImage = [rep CGImageForProposedRect:NULL context:nil hints:nil];
    NSCGImageRep *cgRep = [[NSCGImageRep alloc] initWithCGImage:cgImage];
    if (cgRep == nil || cgRep.size.width != 1 || cgRep.size.height != 1)
        return 4;
    return 0;
}
