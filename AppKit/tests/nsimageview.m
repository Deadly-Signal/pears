// SPDX-License-Identifier: MIT
// Focused NSImageView property and invalid-enum behavior checks.
#import <AppKit/NSImageView.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSMenuItem.h>

@interface NSImageViewDrawProbe : NSImage
@property (nonatomic) unsigned int drawCount;
@end

@implementation NSImageViewDrawProbe
- (instancetype)init
{
    return [super initWithSize:NSMakeSize(10.0, 10.0)];
}

- (void)drawInRect:(NSRect)rect
          fromRect:(NSRect)fromRect
         operation:(NSCompositingOperation)operation
          fraction:(double)fraction
{
    (void)rect;
    (void)fromRect;
    (void)operation;
    (void)fraction;
    self.drawCount++;
}
@end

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
    // Reassigning the same image and normalized geometry is a no-op; verify
    // object identity remains stable while exercising every setter path.
    NSImageViewDrawProbe *probe = [[NSImageViewDrawProbe alloc] init];
    view.image = probe;
    view.image = probe;
    view.imageAlignment = NSImageAlignTopLeft;
    view.imageScaling = NSImageScaleAxesIndependently;
    view.imageFrameStyle = NSImageFramePhoto;
    if (view.image != probe)
        return 12;

    // Nonzero signed-char inputs are normalized to a stable boolean value.
    view.editable = -1;
    view.allowsCutCopyPaste = -1;
    view.animates = -3;
    if (!view.isEditable || !view.allowsCutCopyPaste || !view.animates)
        return 4;
    view.editable = 1;
    if (!view.isEditable)
        return 13;

    NSMenuItem *copyItem = [[NSMenuItem alloc] initWithTitle:@"Copy"
        action:@selector(copy:) keyEquivalent:@""];
    NSMenuItem *cutItem = [[NSMenuItem alloc] initWithTitle:@"Cut"
        action:@selector(cut:) keyEquivalent:@""];
    NSMenuItem *pasteItem = [[NSMenuItem alloc] initWithTitle:@"Paste"
        action:@selector(paste:) keyEquivalent:@""];
    if (![view validateMenuItem:copyItem] ||
        ![view validateMenuItem:cutItem] ||
        ![view validateMenuItem:pasteItem])
        return 5;

    view.editable = 0;
    view.allowsCutCopyPaste = 0;
    view.animates = 0;
    if (view.isEditable || view.allowsCutCopyPaste || view.animates ||
        [view validateMenuItem:copyItem] ||
        [view validateMenuItem:cutItem] ||
        [view validateMenuItem:pasteItem])
        return 6;

    // Tahoe's flag setter keeps only the low input bit, unlike the other
    // signed-char boolean properties which normalize all nonzero values.
    view.allowsCutCopyPaste = 2;
    if (view.allowsCutCopyPaste)
        return 7;
    view.allowsCutCopyPaste = 3;
    if (!view.allowsCutCopyPaste)
        return 8;

    view.imageAlignment = ~0ULL;
    view.imageScaling = ~0ULL;
    view.imageFrameStyle = ~0ULL;
    if (view.imageAlignment != NSImageAlignCenter ||
        view.imageScaling != NSImageScaleProportionallyDown ||
        view.imageFrameStyle != NSImageFrameNone)
        return 9;

    view.imageAlignment = NSImageAlignCenter;
    view.imageScaling = NSImageScaleProportionallyDown;
    [view drawRect:NSMakeRect(0.0, 0.0, 5.0, 5.0)];
    if (probe.drawCount != 0)
        return 10;
    [view drawRect:NSMakeRect(35.0, 25.0, 10.0, 10.0)];
    return probe.drawCount == 1 ? 0 : 11;
}
