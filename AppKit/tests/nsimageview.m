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
        view.imageFrameStyle != NSImageFrameNone || view.isEditable ||
        view.allowsCutCopyPaste || view.animates)
        return 2;

    view.imageAlignment = NSImageAlignTopLeft;
    view.imageScaling = NSImageScaleAxesIndependently;
    view.imageFrameStyle = NSImageFramePhoto;
    if (view.imageAlignment != NSImageAlignTopLeft ||
        view.imageScaling != NSImageScaleAxesIndependently ||
        view.imageFrameStyle != NSImageFramePhoto)
        return 3;

    // Nonzero signed-char inputs are normalized to a stable boolean value.
    view.editable = -1;
    view.allowsCutCopyPaste = 2;
    view.animates = -3;
    if (!view.isEditable || !view.allowsCutCopyPaste || !view.animates)
        return 4;

    view.editable = 0;
    view.allowsCutCopyPaste = 0;
    view.animates = 0;
    if (view.isEditable || view.allowsCutCopyPaste || view.animates)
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
