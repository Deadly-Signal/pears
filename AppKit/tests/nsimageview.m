// SPDX-License-Identifier: MIT
// Focused NSImageView property and invalid-enum behavior checks.
#import <AppKit/NSImageView.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSData.h>

@interface NSImageView (NSImageViewCellTestAccess)
- (void)setCell:(NSCell *)cell;
@end

@interface NSImageViewDrawProbe : NSImage
@property (nonatomic) unsigned int drawCount;
- (NSData *)TIFFRepresentation;
@end

@interface NSImageViewInvalidationProbe : NSImageView
@property (nonatomic) unsigned int invalidationCount;
@end

@implementation NSImageViewInvalidationProbe
- (void)setNeedsDisplay:(BOOL)needsDisplay
{
    if (needsDisplay)
        self.invalidationCount++;
}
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

- (NSData *)TIFFRepresentation
{
    const unsigned char bytes[] = { 0x49, 0x49, 0x2a, 0x00 };
    return [NSData dataWithBytes:bytes length:sizeof(bytes)];
}
@end

@interface NSImageViewCellProbe : NSCell
@property (nonatomic) unsigned long long alignment;
@property (nonatomic) unsigned long long scaling;
@property (nonatomic) unsigned long long frameStyle;
@property (nonatomic) signed char animationValue;
- (void)setImageAlignment:(unsigned long long)value;
- (void)setImageScaling:(unsigned long long)value;
- (void)setImageFrameStyle:(unsigned long long)value;
- (void)setAnimates:(signed char)value;
@end

@implementation NSImageViewCellProbe
- (void)setImageAlignment:(unsigned long long)value { self.alignment = value; }
- (void)setImageScaling:(unsigned long long)value { self.scaling = value; }
- (void)setImageFrameStyle:(unsigned long long)value { self.frameStyle = value; }
- (void)setAnimates:(signed char)value { self.animationValue = value; }
@end

int main(void)
{
    NSImageViewInvalidationProbe *invalidationProbe =
        [[NSImageViewInvalidationProbe alloc] initWithFrame:NSZeroRect];
    if (invalidationProbe == nil)
        return 22;
    invalidationProbe.invalidationCount = 0;
    [invalidationProbe _iconAppearanceConfigurationDidChange:nil];
    if (invalidationProbe.invalidationCount != 1)
        return 23;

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
    NSImageViewCellProbe *cellProbe = [[NSImageViewCellProbe alloc] init];
    [view setCell:cellProbe];
    view.imageAlignment = NSImageAlignRight;
    view.imageScaling = NSImageScaleNone;
    view.imageFrameStyle = NSImageFrameGroove;
    view.animates = 1;
    if (cellProbe.alignment != NSImageAlignRight ||
        cellProbe.scaling != NSImageScaleNone ||
        cellProbe.frameStyle != NSImageFrameGroove || !cellProbe.animationValue)
        return 21;
    [view setCell:nil];
    // Reassigning the same image and normalized geometry is a no-op; verify
    // object identity remains stable while exercising every setter path.
    NSImageViewDrawProbe *probe = [[NSImageViewDrawProbe alloc] init];
    view.image = probe;
    view.image = probe;
    view.allowsCutCopyPaste = 1;
    if ([view draggingSourceOperationMaskForLocal:YES] != 1ULL)
        return 24;
    view.allowsCutCopyPaste = 0;
    if ([view draggingSourceOperationMaskForLocal:NO] != 0ULL)
        return 25;
    view.imageAlignment = NSImageAlignTopLeft;
    view.imageScaling = NSImageScaleAxesIndependently;
    view.imageFrameStyle = NSImageFramePhoto;
    if (view.image != probe)
        return 12;
    NSSize intrinsicSize = view.intrinsicContentSize;
    if (intrinsicSize.width != 18.0 || intrinsicSize.height != 18.0)
        return 19;
    struct CGRect drawingRect = [view _drawingRectForImage];
    if (drawingRect.origin.x != 4.0 || drawingRect.origin.y != 4.0 ||
        drawingRect.size.width != 72.0 || drawingRect.size.height != 52.0)
        return 17;

    // Nonzero signed-char inputs are normalized to a stable boolean value.
    view.editable = -1;
    view.allowsCutCopyPaste = -1;
    view.animates = -3;
    if (!view.isEditable || !view.allowsCutCopyPaste || !view.animates)
        return 4;
    view.editable = 1;
    if (!view.isEditable)
        return 13;

    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    [pasteboard clearContents];
    view.allowsCutCopyPaste = 1;
    [view copy:nil];
    NSData *copiedImage = [pasteboard dataForType:@"NSTIFFPboardType"];
    if (copiedImage == nil || copiedImage.length != 4 ||
        view.image != probe)
        return 14;
    [view cut:nil];
    if (view.image != nil ||
        [pasteboard dataForType:@"NSTIFFPboardType"] == nil)
        return 15;
    view.image = probe;
    view.editable = 0;
    [view cut:nil];
    if (view.image != probe)
        return 16;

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
    view.imageFrameStyle = NSImageFrameNone;
    intrinsicSize = view.intrinsicContentSize;
    if (intrinsicSize.width != 10.0 || intrinsicSize.height != 10.0)
        return 20;
    drawingRect = [view _drawingRectForImage];
    if (drawingRect.origin.x != 35.0 || drawingRect.origin.y != 25.0 ||
        drawingRect.size.width != 10.0 || drawingRect.size.height != 10.0)
        return 18;
    [view drawRect:NSMakeRect(0.0, 0.0, 5.0, 5.0)];
    if (probe.drawCount != 0)
        return 10;
    [view drawRect:NSMakeRect(35.0, 25.0, 10.0, 10.0)];
    return probe.drawCount == 1 ? 0 : 11;
}
