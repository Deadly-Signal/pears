// SPDX-License-Identifier: MIT
// Covers image metadata, named caching, selection, and image-view layout state.
#import <AppKit/NSImage.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(20.0, 10.0)];
    if (image == nil || !image.isValid || image.representations.count != 0)
        return 1;

    image.accessibilityDescription = @"Sample illustration";
    image.template = YES;
    image.tintColor = [NSColor blackColor];
    if (!image.isTemplate ||
        ![image.accessibilityDescription isEqualToString:@"Sample illustration"] ||
        image.tintColor == nil)
        return 2;
    if (![image setName:@"pears-batch-image"])
        return 3;
    [NSImage registerImage:image forName:@"pears-batch-image"];
    if ([NSImage imageNamed:@"pears-batch-image"] != image)
        return 4;
    [NSImage unregisterImageForName:@"pears-batch-image"];

    NSImageView *view = [NSImageView imageViewWithImage:image];
    if (view == nil || ![view.accessibilityLabel
            isEqualToString:@"Sample illustration"])
        return 5;
    view.frame = NSMakeRect(0.0, 0.0, 80.0, 60.0);
    view.imageScaling = NSImageScaleProportionallyDown;
    view.imageAlignment = NSImageAlignTopRight;
    view.imageFrameStyle = NSImageFrameGroove;
    NSRect destination = view._drawingRectForImage;
    if (destination.size.width != 20.0 || destination.size.height != 10.0 ||
        destination.origin.x <= 0.0 || destination.origin.y <= 0.0)
        return 6;
    view.templateTintColor = [NSColor whiteColor];
    if (view.templateTintColor == nil)
        return 7;
    view.image = nil;
    if (view.image != nil || view.accessibilityLabel != nil)
        return 8;
    return 0;
}
