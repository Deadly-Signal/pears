// SPDX-License-Identifier: MIT
#import <AppKit/NSTableHeaderCell.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSView.h>
#import <AppKit/NSControl.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsHeaderSortableKey;
static char PearsHeaderShowsIndicatorKey;
static char PearsHeaderAscendingKey;
static char PearsHeaderPriorityKey;
static char PearsHeaderHighlightKey;
static char PearsHeaderIndicatorImageKey;
static char PearsHeaderIndicatorVisibleKey;

@implementation NSTableHeaderCell

- (BOOL)isOpaque
{
    return NO;
}

- (void)_setIndicatorImage:(id)image
{
    // Tahoe stores this private override as a retained associated object; the
    // cell itself has no additional ivars in the measured x86-64 layout.
    objc_setAssociatedObject(self, &PearsHeaderIndicatorImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (id)_indicatorImage
{
    return objc_getAssociatedObject(self, &PearsHeaderIndicatorImageKey);
}

- (void)_setSortable:(signed char)sortable
{
    objc_setAssociatedObject(self, &PearsHeaderSortableKey,
                             @(sortable != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!sortable)
        [self _setSortable:0 showSortIndicator:0 ascending:1 priority:0
          highlightForSort:0];
    [(NSView *)self.controlView setNeedsDisplay:YES];
}

- (void)_setSortable:(signed char)sortable
   showSortIndicator:(signed char)show
           ascending:(signed char)ascending
            priority:(long long)priority
     highlightForSort:(signed char)highlight
{
    NSNumber *oldVisible = objc_getAssociatedObject(
        self, &PearsHeaderIndicatorVisibleKey);
    BOOL changed = oldVisible == nil || oldVisible.boolValue != (show && sortable);
    objc_setAssociatedObject(self, &PearsHeaderSortableKey,
                             @(sortable != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsHeaderShowsIndicatorKey,
                             @(sortable && show), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsHeaderAscendingKey,
                             @(ascending != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsHeaderPriorityKey,
                             @(priority), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsHeaderHighlightKey,
                             @(highlight != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsHeaderIndicatorVisibleKey,
                             @(show && sortable), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (changed || highlight)
        [(NSView *)self.controlView setNeedsDisplay:YES];
}

- (signed char)_shouldLeaveSpaceForSortIndicator
{
    return [objc_getAssociatedObject(self, &PearsHeaderSortableKey) boolValue];
}

- (signed char)_shouldShowHighlightForSort
{
    return [objc_getAssociatedObject(self, &PearsHeaderHighlightKey) boolValue];
}

- (struct CGRect)drawingRectForBounds:(struct CGRect)bounds
{
    struct CGRect textRect = [super drawingRectForBounds:bounds];
    if (![self _shouldLeaveSpaceForSortIndicator])
        return textRect;

    struct CGRect indicator = [self sortIndicatorRectForBounds:bounds];
    double reserve = indicator.size.width + 4.0;
    if (reserve > textRect.size.width)
        reserve = textRect.size.width;
    textRect.size.width -= reserve;
    return textRect;
}

- (signed char)_useRTL
{
    return [self userInterfaceLayoutDirection] == 1;
}

- (struct CGRect)sortIndicatorRectForBounds:(struct CGRect)bounds
{
    // Tahoe uses the text field cell's sort-direction flag for RTL placement
    // and vertically centers a square indicator, rounding its origin up.
    double side = bounds.size.height;
    if (side < 0.0)
        side = 0.0;
    BOOL rightToLeft = [self _useRTL] != 0;
    double x = rightToLeft ? bounds.origin.x
                           : bounds.origin.x + bounds.size.width - side;
    double y = bounds.origin.y + (bounds.size.height - side) / 2.0;
    double integralY = (double)(long long)y;
    if (integralY < y)
        integralY += 1.0;
    return (struct CGRect){{x, integralY}, {side, side}};
}

- (void)drawSortIndicatorWithFrame:(struct CGRect)frame
                            inView:(id)view
                         ascending:(signed char)ascending
                          priority:(long long)priority
{
    if (frame.size.width <= 0.0 || frame.size.height <= 0.0)
        return;

    id indicatorImage = [self _indicatorImage];
    if (indicatorImage != nil) {
        [indicatorImage drawInRect:frame
                         fromRect:NSZeroRect
                        operation:NSCompositeSourceOver
                         fraction:1.0];
        (void)view;
        (void)ascending;
        (void)priority;
        return;
    }

    double inset = frame.size.width < frame.size.height
        ? frame.size.width * 0.2 : frame.size.height * 0.2;
    struct CGRect glyphFrame = {
        {frame.origin.x + inset, frame.origin.y + inset},
        {frame.size.width - 2.0 * inset, frame.size.height - 2.0 * inset}
    };
    if (glyphFrame.size.width <= 0.0 || glyphFrame.size.height <= 0.0)
        return;

    NSBezierPath *glyph = [NSBezierPath bezierPath];
    double centerX = glyphFrame.origin.x + glyphFrame.size.width / 2.0;
    double centerY = glyphFrame.origin.y + glyphFrame.size.height / 2.0;
    double priorityInset = priority > 0
        ? fmin(glyphFrame.size.width * 0.15, (double)priority) : 0.0;
    if (ascending) {
        [glyph moveToPoint:(NSPoint){glyphFrame.origin.x + priorityInset,
                                     centerY - glyphFrame.size.height * 0.22}];
        [glyph lineToPoint:(NSPoint){glyphFrame.origin.x + glyphFrame.size.width -
                                     priorityInset,
                                     centerY - glyphFrame.size.height * 0.22}];
        [glyph lineToPoint:(NSPoint){centerX, glyphFrame.origin.y +
                                     glyphFrame.size.height}];
    } else {
        [glyph moveToPoint:(NSPoint){glyphFrame.origin.x + priorityInset,
                                     centerY + glyphFrame.size.height * 0.22}];
        [glyph lineToPoint:(NSPoint){glyphFrame.origin.x + glyphFrame.size.width -
                                     priorityInset,
                                     centerY + glyphFrame.size.height * 0.22}];
        [glyph lineToPoint:(NSPoint){centerX, glyphFrame.origin.y}];
    }
    [glyph closePath];
    [[NSColor controlTextColor] set];
    [glyph fill];
}

- (void)drawInteriorWithFrame:(NSRect)frame inView:(NSView *)view
{
    [super drawInteriorWithFrame:frame inView:view];
    struct CGRect indicator = [self sortIndicatorRectForBounds:frame];
    if ([objc_getAssociatedObject(self, &PearsHeaderIndicatorVisibleKey)
            boolValue]) {
        [self drawSortIndicatorWithFrame:indicator inView:view
                               ascending:[objc_getAssociatedObject(
                                   self, &PearsHeaderAscendingKey) boolValue]
                                priority:[objc_getAssociatedObject(
                                    self, &PearsHeaderPriorityKey) longLongValue]];
    }
}

@end
