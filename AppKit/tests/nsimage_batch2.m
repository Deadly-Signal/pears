// SPDX-License-Identifier: MIT
// Focused coverage for image providers and image-view interaction state.
#import <AppKit/NSImage.h>
#import <AppKit/NSImageView.h>

int main(void)
{
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(24.0, 12.0)];
    if (image == nil)
        return 1;
    image.matchesOnMultipleResolution = 1;
    image.usesEPSOnResolutionMismatch = 1;
    if (!image.matchesOnMultipleResolution || !image.usesEPSOnResolutionMismatch)
        return 2;
    image.matchesOnMultipleResolution = 0;
    image.usesEPSOnResolutionMismatch = 0;
    if (image.matchesOnMultipleResolution || image.usesEPSOnResolutionMismatch)
        return 3;

    NSImageView *view = [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, 40, 30)];
    if (view == nil)
        return 4;
    id target = [[NSObject alloc] init];
    SEL action = @selector(description);
    view.target = target;
    view.action = action;
    view.image = image;
    if (view.target != target || view.action != action || view.image != image)
        return 5;
    [view _setRejectsMultiFileDrops:1];
    if (![view _rejectsMultiFileDrops] || view.wantsUpdateLayer)
        return 6;
    [view updateLayer];
    [view _setRejectsMultiFileDrops:0];
    return [view _rejectsMultiFileDrops] ? 7 : 0;
}
