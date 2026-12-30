// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitView.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSMutableArray.h>
#import <objc/runtime.h>
#include <math.h>

static char NSSplitViewDividerColorKey;

static double NSSplitViewAxisLength(NSRect rect, signed char vertical)
{
    return vertical ? rect.size.width : rect.size.height;
}

static NSRect NSSplitViewSubviewFrame(NSRect frame, signed char vertical,
    double origin, double length)
{
    if (vertical) {
        frame.origin.x = origin;
        frame.size.width = length;
    } else {
        frame.origin.y = origin;
        frame.size.height = length;
    }
    return frame;
}

static BOOL NSSplitViewDividerPositionBounds(NSSplitView *splitView,
    long long index, double *minimum, double *maximum)
{
    NSUInteger count = splitView.arrangedSubviews.count;
    if (index < 0 || (unsigned long long)index + 1 >= count ||
        minimum == NULL || maximum == NULL)
        return NO;

    BOOL vertical = splitView.isVertical;
    NSRect bounds = splitView.bounds;
    double start = vertical ? bounds.origin.x : bounds.origin.y;
    double length = NSSplitViewAxisLength(bounds, vertical);
    double low = start;
    double high = fmax(start, start + length - splitView.dividerThickness);
    id<NSSplitViewDelegate> delegate = splitView.delegate;

    if ([delegate respondsToSelector:
            @selector(splitView:constrainMinCoordinate:ofSubviewAt:)]) {
        double proposed = [delegate splitView:splitView
            constrainMinCoordinate:low ofSubviewAt:index];
        if (isfinite(proposed))
            low = fmax(low, proposed);
    }
    if ([delegate respondsToSelector:
            @selector(splitView:constrainMaxCoordinate:ofSubviewAt:)]) {
        double proposed = [delegate splitView:splitView
            constrainMaxCoordinate:high ofSubviewAt:index];
        if (isfinite(proposed))
            high = fmin(high, proposed);
    }

    // Conflicting delegate limits must not reverse the range or force a jump.
    // Hold the current divider position until a valid range is supplied.
    if (low > high) {
        NSView *leading = splitView.arrangedSubviews[(NSUInteger)index];
        NSRect frame = leading.frame;
        double current = vertical ? NSMaxX(frame) : NSMaxY(frame);
        double fallback = fmin(start + length - splitView.dividerThickness,
                               fmax(start, current));
        low = fallback;
        high = fallback;
    }

    *minimum = low;
    *maximum = high;
    return YES;
}

@implementation NSSplitView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _dividerStyle = NSSplitViewDividerStyleThick;
        _arrangedSubviews = [[NSMutableArray alloc] init];
        _svFlags.isVertical = 1;
    }
    return self;
}

- (signed char)isVertical { return _svFlags.isVertical; }
- (void)setVertical:(signed char)value
{
    _svFlags.isVertical = value != 0;
    [self adjustSubviews];
}

- (long long)dividerStyle { return _dividerStyle; }
- (void)setDividerStyle:(long long)value
{
    if (value < NSSplitViewDividerStyleThick ||
        value > NSSplitViewDividerStylePaneSplitter)
        value = NSSplitViewDividerStyleThick;
    _dividerStyle = value;
    [self adjustSubviews];
}

- (NSString *)autosaveName { return _autosaveName; }
- (void)setAutosaveName:(NSString *)name { _autosaveName = [name copy]; }
- (id)delegate { return _delegateValue; }
- (void)setDelegate:(id)delegate { _delegateValue = delegate; }
- (NSColor *)dividerColor
{
    return objc_getAssociatedObject(self, &NSSplitViewDividerColorKey);
}
- (void)setDividerColor:(NSColor *)color
{
    objc_setAssociatedObject(self, &NSSplitViewDividerColorKey, color,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _svFlags.dividerColorSet = color != nil;
}

- (double)dividerThickness
{
    return _dividerStyle == NSSplitViewDividerStyleThin ? 1.0 : 10.0;
}

- (NSArray<NSView *> *)arrangedSubviews
{
    return [_arrangedSubviews copy] ?: @[];
}

- (signed char)arrangesAllSubviews
{
    return !_svFlags.doesNotArrangeAllSubviews;
}
- (void)setArrangesAllSubviews:(signed char)value
{
    _svFlags.doesNotArrangeAllSubviews = value == 0;
    if (value) {
        for (NSView *subview in self.subviews)
            if (![_arrangedSubviews containsObject:subview])
                [_arrangedSubviews addObject:subview];
    }
    [self adjustSubviews];
}

- (void)addSubview:(NSView *)subview
{
    if (subview == nil || subview == self)
        return;
    [super addSubview:subview];
    if (self.arrangesAllSubviews &&
        ![_arrangedSubviews containsObject:subview])
        [_arrangedSubviews addObject:subview];
    [self adjustSubviews];
}

- (void)addArrangedSubview:(NSView *)subview
{
    [self insertArrangedSubview:subview atIndex:(long long)_arrangedSubviews.count];
}

- (void)insertArrangedSubview:(NSView *)subview atIndex:(long long)index
{
    if (subview == nil || subview == self ||
        [_arrangedSubviews containsObject:subview])
        return;
    if (index < 0)
        index = 0;
    if ((unsigned long long)index > _arrangedSubviews.count)
        index = (long long)_arrangedSubviews.count;
    if (subview.superview != self)
        [super addSubview:subview];
    [_arrangedSubviews insertObject:subview atIndex:(NSUInteger)index];
    [self adjustSubviews];
}

- (void)removeArrangedSubview:(NSView *)subview
{
    NSUInteger index = [_arrangedSubviews indexOfObjectIdenticalTo:subview];
    if (index == NSNotFound)
        return;
    [_arrangedSubviews removeObjectAtIndex:index];
    [self adjustSubviews];
}

- (void)setSubviews:(NSArray<NSView *> *)subviews
{
    for (NSView *oldSubview in self.subviews)
        [oldSubview removeFromSuperview];
    [_arrangedSubviews removeAllObjects];
    for (NSView *subview in subviews)
        [self addSubview:subview];
    [self adjustSubviews];
}

- (void)adjustSubviews
{
    NSUInteger count = _arrangedSubviews.count;
    if (count == 0)
        return;
    BOOL vertical = self.isVertical;
    NSRect bounds = self.bounds;
    double fullLength = NSSplitViewAxisLength(bounds, vertical);
    double dividerTotal = (double)(count - 1) * self.dividerThickness;
    double paneLength = fmax(0.0, (fullLength - dividerTotal) / (double)count);
    double origin = vertical ? bounds.origin.x : bounds.origin.y;
    for (NSView *subview in _arrangedSubviews) {
        NSRect frame = NSSplitViewSubviewFrame(subview.frame, vertical,
            origin, paneLength);
        [subview setFrame:frame];
        origin += paneLength + self.dividerThickness;
    }
}

- (void)resizeSubviewsWithOldSize:(NSSize)oldSize
{
    (void)oldSize;
    [self adjustSubviews];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self adjustSubviews];
}

- (void)layout { [self adjustSubviews]; }

- (double)positionOfDividerAtIndex:(long long)index
{
    if (index < 0 || (unsigned long long)index + 1 >= _arrangedSubviews.count)
        return -1.0;
    BOOL vertical = self.isVertical;
    NSRect first = [_arrangedSubviews[(NSUInteger)index] frame];
    return (vertical ? first.origin.x + first.size.width
                     : first.origin.y + first.size.height);
}

- (double)minPossiblePositionOfDividerAtIndex:(long long)index
{
    double minimum = 0.0;
    double maximum = 0.0;
    return NSSplitViewDividerPositionBounds(self, index, &minimum, &maximum) ?
        minimum : -1.0;
}

- (double)maxPossiblePositionOfDividerAtIndex:(long long)index
{
    double minimum = 0.0;
    double maximum = 0.0;
    return NSSplitViewDividerPositionBounds(self, index, &minimum, &maximum) ?
        maximum : -1.0;
}

- (void)setPosition:(double)position ofDividerAtIndex:(long long)index
{
    if (!isfinite(position) || index < 0 ||
        (unsigned long long)index + 1 >= _arrangedSubviews.count)
        return;
    NSView *leading = _arrangedSubviews[(NSUInteger)index];
    NSView *trailing = _arrangedSubviews[(NSUInteger)index + 1];
    BOOL vertical = self.isVertical;
    NSRect leadingFrame = leading.frame;
    NSRect trailingFrame = trailing.frame;
    double current = vertical
        ? leadingFrame.origin.x + leadingFrame.size.width
        : leadingFrame.origin.y + leadingFrame.size.height;
    double minPosition = 0.0;
    double maxPosition = 0.0;
    if (!NSSplitViewDividerPositionBounds(self, index, &minPosition,
                                          &maxPosition))
        return;
    id<NSSplitViewDelegate> delegate = self.delegate;
    SEL constrainSelector =
        @selector(splitView:constrainSplitPosition:ofSubviewAt:);
    if ([delegate respondsToSelector:constrainSelector]) {
        double proposed = [delegate splitView:self
            constrainSplitPosition:position ofSubviewAt:index];
        if (isfinite(proposed))
            position = proposed;
    }
    position = fmin(maxPosition, fmax(minPosition, position));
    double delta = position - current;
    double trailingLength = vertical ? trailingFrame.size.width
                                     : trailingFrame.size.height;
    delta = fmax(-((vertical ? leadingFrame.size.width : leadingFrame.size.height)),
        fmin(trailingLength, delta));
    double actualPosition = current + delta;
    leadingFrame = NSSplitViewSubviewFrame(leadingFrame, vertical,
        vertical ? leadingFrame.origin.x : leadingFrame.origin.y,
        vertical ? leadingFrame.size.width + delta
                 : leadingFrame.size.height + delta);
    if (vertical)
        trailingFrame.origin.x = actualPosition + self.dividerThickness;
    else
        trailingFrame.origin.y = actualPosition + self.dividerThickness;
    trailingFrame = NSSplitViewSubviewFrame(trailingFrame, vertical,
        vertical ? trailingFrame.origin.x : trailingFrame.origin.y,
        trailingLength - delta);
    [leading setFrame:leadingFrame];
    [trailing setFrame:trailingFrame];
}

- (void)drawDividerInRect:(NSRect)rect
{
    if (rect.size.width <= 0.0 || rect.size.height <= 0.0)
        return;

    NSColor *color = self.dividerColor;
    if (color == nil) {
        // Tahoe's default divider uses the current appearance's separator-like
        // tone. The local color surface has no separator color yet.
        color = [NSColor grayColor];
    }
    [color setFill];
    NSRectFill(rect);
}

- (NSView *)hitTest:(NSPoint)point
{
    NSView *hit = [super hitTest:point];
    if (hit == nil || hit == self || self.ignoresMouseEvents)
        return hit;

    BOOL vertical = self.isVertical;
    double coordinate = vertical ? point.x : point.y;
    double perpendicular = vertical ? point.y : point.x;
    NSRect bounds = self.bounds;
    double perpendicularStart = vertical ? bounds.origin.y : bounds.origin.x;
    double perpendicularEnd = perpendicularStart +
        (vertical ? bounds.size.height : bounds.size.width);
    if (perpendicular < perpendicularStart || perpendicular >= perpendicularEnd)
        return hit;

    NSUInteger count = _arrangedSubviews.count;
    double thickness = self.dividerThickness;
    for (NSUInteger index = 0; index + 1 < count; index++) {
        double dividerStart = [self positionOfDividerAtIndex:(long long)index];
        if (coordinate >= dividerStart &&
            coordinate < dividerStart + thickness)
            return self;
    }
    return hit;
}

@end
