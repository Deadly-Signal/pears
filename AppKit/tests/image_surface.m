// SPDX-License-Identifier: MIT
// Cross-link NSImage file/source initializers and the NSImageView subset.
#import <AppKit/NSImage.h>
#import <AppKit/NSImageView.h>

int main(void)
{
    if ([NSImage imageNamed:nil] != nil ||
        [NSImage imageNamed:@""] != nil ||
        [NSImage imageNamed:@"pears-fixture-resource-that-does-not-exist"] != nil)
        return 7;
    NSImage *frameworkImage = [NSImage imageNamed:@"NSApplicationIcon"];
    NSImage *repeatedFrameworkImage = [NSImage imageNamed:@"NSApplicationIcon"];
    if (frameworkImage != nil &&
        (frameworkImage != repeatedFrameworkImage || !frameworkImage.isValid ||
         ![frameworkImage.name isEqualToString:@"NSApplicationIcon"]))
        return 8;

    if ([[NSImage alloc] initWithContentsOfFile:nil] != nil ||
        [[NSImage alloc] initWithContentsOfURL:nil] != nil ||
        [[NSImage alloc] initWithCGImage:NULL size:NSZeroSize] != nil)
        return 1;

    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(32, 24)];
    if (image == nil || !image.isValid || image.size.width != 32 ||
        image.size.height != 24)
        return 2;

    image.backgroundColor = [NSColor colorWithCalibratedRed:0.2 green:0.4
                                                        blue:0.6 alpha:1.0];
    [image drawInRect:NSMakeRect(0, 0, 16, 12)
             fromRect:NSMakeRect(4, 3, 20, 15)
            operation:NSCompositeCopy
             fraction:0.75];
    [image drawInRect:NSMakeRect(16, 0, 16, 12)
             fromRect:NSZeroRect
            operation:NSCompositeSourceOver
             fraction:1.0];
    if (![image setName:@"desktop-icon"] ||
        ![image.name isEqualToString:@"desktop-icon"])
        return 3;

    NSImageView *view = [NSImageView imageViewWithImage:image];
    if (view == nil || view.image != image)
        return 4;
    view.imageAlignment = NSImageAlignBottomRight;
    view.imageScaling = NSImageScaleProportionallyUpOrDown;
    view.imageFrameStyle = NSImageFrameGroove;
    if (view.imageAlignment != NSImageAlignBottomRight ||
        view.imageScaling != NSImageScaleProportionallyUpOrDown ||
        view.imageFrameStyle != NSImageFrameGroove)
        return 5;

    view.imageAlignment = ~0ULL;
    view.imageScaling = ~0ULL;
    view.imageFrameStyle = ~0ULL;
    return view.imageAlignment == NSImageAlignCenter &&
                   view.imageScaling == NSImageScaleProportionallyDown &&
                   view.imageFrameStyle == NSImageFrameNone
               ? 0
               : 6;
}
