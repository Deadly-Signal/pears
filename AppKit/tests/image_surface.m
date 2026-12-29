// SPDX-License-Identifier: MIT
// Cross-link the solid-color NSImage and NSImageView subset.
#import <AppKit/NSImage.h>
#import <AppKit/NSImageView.h>

int main(void)
{
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(32, 24)];
    if (image == nil || !image.isValid || image.size.width != 32 ||
        image.size.height != 24)
        return 1;

    image.backgroundColor = [NSColor colorWithCalibratedRed:0.2 green:0.4
                                                        blue:0.6 alpha:1.0];
    if (![image setName:@"desktop-icon"] ||
        ![image.name isEqualToString:@"desktop-icon"])
        return 2;

    NSImageView *view = [NSImageView imageViewWithImage:image];
    if (view == nil || view.image != image)
        return 3;
    view.imageAlignment = 1;
    view.imageScaling = 2;
    view.imageFrameStyle = 1;
    return view.imageAlignment == 1 && view.imageScaling == 2 &&
                   view.imageFrameStyle == 1
               ? 0
               : 4;
}
