// SPDX-License-Identifier: MIT
// Focused NSImageView property and invalid-enum behavior checks.
#import <AppKit/NSImageView.h>

int main(void)
{
    NSImageView *view = [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, 80, 60)];
    if (view == nil)
        return 1;

    if (view.image != nil || view.imageAlignment != NSImageAlignCenter ||
        view.imageScaling != NSImageScaleProportionallyDown ||
        view.imageFrameStyle != NSImageFrameNone)
        return 2;

    view.imageAlignment = NSImageAlignTopLeft;
    view.imageScaling = NSImageScaleAxesIndependently;
    view.imageFrameStyle = NSImageFramePhoto;
    if (view.imageAlignment != NSImageAlignTopLeft ||
        view.imageScaling != NSImageScaleAxesIndependently ||
        view.imageFrameStyle != NSImageFramePhoto)
        return 3;

    view.imageAlignment = ~0ULL;
    view.imageScaling = ~0ULL;
    view.imageFrameStyle = ~0ULL;
    return view.imageAlignment == NSImageAlignCenter &&
                   view.imageScaling == NSImageScaleProportionallyDown &&
                   view.imageFrameStyle == NSImageFrameNone
               ? 0
               : 4;
}
