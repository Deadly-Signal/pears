// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitView.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSMutableArray.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSViewController.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>
#include <stdlib.h>
#include <float.h>

@interface NSObject (NSSplitViewOwnerAccess)
- (NSArray *)splitViewItems;
- (double)minimumThicknessForInlineSidebars;
- (float)splitView:(NSSplitView *)view
    holdingPriorityForViewAtIndex:(long long)index;
- (signed char)splitView:(NSSplitView *)view
    shouldHideDividerAtIndex:(long long)index;
- (signed char)splitView:(NSSplitView *)view
    shouldHideDividerAtIndex:(long long)index;
@end

@interface NSSplitView (NSSplitViewAutosavePrivate)
- (void)_saveDividerPositions;
- (void)_restorePendingDividerPositions;
@end

static char NSSplitViewDividerColorKey;
static char NSSplitViewOwnerKey;
static char NSSplitViewRestoringAutosaveKey;
static char NSSplitViewPendingAutosaveKey;

static NSString *NSSplitViewAutosaveKey(NSString *name)
{
    return name.length == 0 ? nil : [@"NSSplitView." stringByAppendingString:name];
}

static NSSplitViewItem *NSSplitViewItemForSubview(NSSplitView *splitView,
    NSView *subview)
{
    id owner = objc_getAssociatedObject(splitView, &NSSplitViewOwnerKey);
    if (owner == nil || ![owner respondsToSelector:
            @selector(splitViewItemForViewController:)])
        return nil;
    for (NSSplitViewItem *item in [owner splitViewItems]) {
        NSViewController *controller = item.viewController;
        if (controller.isViewLoaded && controller.view == subview)
            return item;
    }
    return nil;
}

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
    NSArray<NSView *> *arrangedSubviews = splitView.arrangedSubviews;
    NSRect bounds = splitView.bounds;
    double start = vertical ? bounds.origin.x : bounds.origin.y;
    double length = NSSplitViewAxisLength(bounds, vertical);
    if (!isfinite(start) || !isfinite(length) || length < 0.0)
        return NO;
    double low = start;
    double high = fmax(start, start + length - splitView.dividerThickness);
    NSView *leadingView = arrangedSubviews[(NSUInteger)index];
    NSView *trailingView = arrangedSubviews[(NSUInteger)index + 1];
    NSSplitViewItem *leadingItem =
        NSSplitViewItemForSubview(splitView, leadingView);
    NSSplitViewItem *trailingItem =
        NSSplitViewItemForSubview(splitView, trailingView);
    double leadingMinimum = leadingItem != nil &&
        ![leadingItem _isEffectivelyCollapsed] ?
        leadingItem.minimumThickness : 0.0;
    double trailingMinimum = trailingItem != nil &&
        ![trailingItem _isEffectivelyCollapsed] ?
        trailingItem.minimumThickness : 0.0;
    low += fmax(0.0, leadingMinimum);
    high -= fmax(0.0, trailingMinimum);
    id owner = objc_getAssociatedObject(splitView, &NSSplitViewOwnerKey);
    if ([owner respondsToSelector:
            @selector(minimumThicknessForInlineSidebars)]) {
        double sidebarMinimum = [owner minimumThicknessForInlineSidebars];
        if (leadingItem.isSidebar)
            low = fmax(low, start + fmax(0.0, sidebarMinimum));
        if (trailingItem.isSidebar)
            high = fmin(high, start + length - splitView.dividerThickness -
                fmax(0.0, sidebarMinimum));
    }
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
- (void)setAutosaveName:(NSString *)name
{
    _autosaveName = [name copy];
    NSString *key = NSSplitViewAutosaveKey(_autosaveName);
    NSArray *positions = key != nil ?
        [[NSUserDefaults standardUserDefaults] arrayForKey:key] : nil;
    objc_setAssociatedObject(self, &NSSplitViewPendingAutosaveKey, positions,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _restorePendingDividerPositions];
}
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
    return _dividerStyle == NSSplitViewDividerStyleThin ? 1.0 :
        (_dividerStyle == NSSplitViewDividerStylePaneSplitter ? 1.0 : 10.0);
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

- (signed char)isSubviewCollapsed:(NSView *)subview
{
    /*
     * Tahoe's implementation delegates this query to the pane itself. Hidden
     * panes are considered collapsed; panes not owned by this split view do
     * not participate in its collapsed state.
     */
    if (subview == nil || subview.superview != self ||
        ![_arrangedSubviews containsObject:subview])
        return NO;
    return subview.isHidden;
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
    double availableLength = fmax(0.0, fullLength - dividerTotal);
    double currentTotal = 0.0;
    double priorityTotal = 0.0;
    double *lengths = calloc(count, sizeof(*lengths));
    if (lengths == NULL)
        return;

    /*
     * Holding priorities weight each pane's share of a size change. A view
     * with a larger priority resists resizing more strongly; a zero-sized
     * or invalid pane still participates so the result remains deterministic.
     */
    for (NSUInteger index = 0; index < count; index++) {
        NSRect frame = [_arrangedSubviews[index] frame];
        double length = vertical ? frame.size.width : frame.size.height;
        if (!isfinite(length) || length < 0.0)
            length = 0.0;
        lengths[index] = length;
        currentTotal += length;
        float priority = [self holdingPriorityForSubviewAtIndex:
            (long long)index];
        priorityTotal += 1.0 / (double)priority;
    }

    double delta = availableLength - currentTotal;
    if (currentTotal <= 0.0) {
        double equalLength = availableLength / (double)count;
        for (NSUInteger index = 0; index < count; index++)
            lengths[index] = equalLength;
    } else if (delta >= 0.0) {
        for (NSUInteger index = 0; index < count; index++) {
            float priority = [self holdingPriorityForSubviewAtIndex:
                (long long)index];
            lengths[index] += delta * (1.0 / (double)priority) /
                priorityTotal;
        }
    } else {
        double reduction = -delta;
        while (reduction > 1e-9) {
            double weightTotal = 0.0;
            for (NSUInteger index = 0; index < count; index++) {
                if (lengths[index] > 0.0) {
                    float priority = [self holdingPriorityForSubviewAtIndex:
                        (long long)index];
                    weightTotal += lengths[index] / (double)priority;
                }
            }
            if (weightTotal <= 0.0)
                break;

            double appliedTotal = 0.0;
            for (NSUInteger index = 0; index < count; index++) {
                if (lengths[index] <= 0.0)
                    continue;
                float priority = [self holdingPriorityForSubviewAtIndex:
                    (long long)index];
                double share = reduction *
                    (lengths[index] / (double)priority) / weightTotal;
                double applied = fmin(lengths[index], share);
                lengths[index] -= applied;
                appliedTotal += applied;
            }
            if (appliedTotal <= 1e-9)
                break;
            reduction -= appliedTotal;
        }
    }

    for (NSUInteger index = 0; index < count; index++) {
        NSView *subview = _arrangedSubviews[index];
        NSSplitViewItem *item = NSSplitViewItemForSubview(self, subview);
        if (item != nil && [item _isEffectivelyCollapsed])
            lengths[index] = 0.0;
        else if (item != nil) {
            double minimum = isfinite(item.minimumThickness)
                ? fmax(0.0, item.minimumThickness) : 0.0;
            double maximum = isfinite(item.maximumThickness)
                ? fmax(minimum, item.maximumThickness) : DBL_MAX;
            id owner = objc_getAssociatedObject(self, &NSSplitViewOwnerKey);
            if (item.isSidebar && [owner respondsToSelector:
                    @selector(minimumThicknessForInlineSidebars)]) {
                double sidebarMinimum =
                    [owner minimumThicknessForInlineSidebars];
                if (isfinite(sidebarMinimum))
                    minimum = fmax(minimum, fmax(0.0, sidebarMinimum));
            }
            lengths[index] = fmin(maximum, fmax(minimum, lengths[index]));
        }
    }

    /*
     * Item limits are best-effort when the container cannot satisfy all
     * minima. Scale constrained lengths in that impossible case so frames
     * remain finite, non-negative, and inside the split view.
     */
    double constrainedTotal = 0.0;
    for (NSUInteger index = 0; index < count; index++)
        constrainedTotal += lengths[index];
    if (constrainedTotal > availableLength && constrainedTotal > 0.0) {
        double scale = availableLength / constrainedTotal;
        for (NSUInteger index = 0; index < count; index++)
            lengths[index] *= scale;
    }

    double origin = vertical ? bounds.origin.x : bounds.origin.y;
    for (NSUInteger index = 0; index < count; index++) {
        NSView *subview = _arrangedSubviews[index];
        NSRect frame = NSSplitViewSubviewFrame(subview.frame, vertical,
            origin, lengths[index]);
        [subview setFrame:frame];
        origin += lengths[index] + self.dividerThickness;
    }
    free(lengths);
    [self _restorePendingDividerPositions];
    [self _saveDividerPositions];
}

- (void)_restorePendingDividerPositions
{
    NSArray *positions = objc_getAssociatedObject(self,
        &NSSplitViewPendingAutosaveKey);
    NSUInteger dividerCount = _arrangedSubviews.count > 0
        ? _arrangedSubviews.count - 1 : 0;
    if (positions == nil || positions.count != dividerCount)
        return;
    objc_setAssociatedObject(self, &NSSplitViewPendingAutosaveKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSSplitViewRestoringAutosaveKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (NSUInteger index = 0; index < positions.count; index++) {
        id value = positions[index];
        if ([value respondsToSelector:@selector(doubleValue)])
            [self setPosition:[value doubleValue]
                ofDividerAtIndex:(long long)index];
    }
    objc_setAssociatedObject(self, &NSSplitViewRestoringAutosaveKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)_saveDividerPositions
{
    NSString *key = NSSplitViewAutosaveKey(_autosaveName);
    if (key == nil || [objc_getAssociatedObject(self,
            &NSSplitViewRestoringAutosaveKey) boolValue])
        return;
    NSMutableArray *positions = [[NSMutableArray alloc] init];
    for (NSUInteger index = 0; index + 1 < _arrangedSubviews.count; index++)
        [positions addObject:@([self positionOfDividerAtIndex:(long long)index])];
    [[NSUserDefaults standardUserDefaults] setObject:positions forKey:key];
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

- (NSRect)dividerRectAtIndex:(long long)index
{
    NSRect rect = NSZeroRect;
    if (index < 0 || (unsigned long long)index + 1 >= _arrangedSubviews.count)
        return rect;

    BOOL vertical = self.isVertical;
    double position = [self positionOfDividerAtIndex:index];
    NSRect bounds = self.bounds;
    if (!isfinite(position))
        return rect;
    if (vertical) {
        rect.origin.x = position;
        rect.origin.y = bounds.origin.y;
        rect.size.width = self.dividerThickness;
        rect.size.height = fmax(0.0, bounds.size.height);
    } else {
        rect.origin.x = bounds.origin.x;
        rect.origin.y = position;
        rect.size.width = fmax(0.0, bounds.size.width);
        rect.size.height = self.dividerThickness;
    }
    return rect;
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

- (float)holdingPriorityForSubviewAtIndex:(long long)index
{
    if (index < 0 || (unsigned long long)index >= _arrangedSubviews.count)
        return 250.0f;
    NSNumber *priority = [_holdingPrioritiesByViewIndex objectForKey:
        [NSNumber numberWithLongLong:index]];
    float value = priority != nil ? priority.floatValue : 250.0f;
    id<NSSplitViewDelegate> delegate = self.delegate;
    SEL selector = @selector(splitView:holdingPriorityForViewAtIndex:);
    if (priority == nil && [delegate respondsToSelector:selector]) {
        float proposed = [(id)delegate splitView:self
            holdingPriorityForViewAtIndex:index];
        if (isfinite(proposed) && proposed > 0.0f)
            value = proposed;
    }
    return isfinite(value) && value >= 1.0e-6f ? value : 250.0f;
}

- (void)setHoldingPriority:(float)priority forSubviewAtIndex:(long long)index
{
    if (index < 0 || (unsigned long long)index >= _arrangedSubviews.count ||
        !isfinite(priority) || priority <= 0.0f)
        return;
    if (_holdingPrioritiesByViewIndex == nil)
        _holdingPrioritiesByViewIndex = [[NSMutableDictionary alloc] init];
    [_holdingPrioritiesByViewIndex setObject:[NSNumber numberWithFloat:priority]
        forKey:[NSNumber numberWithLongLong:index]];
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
    NSSplitViewItem *leadingItem = NSSplitViewItemForSubview(self, leading);
    NSSplitViewItem *trailingItem = NSSplitViewItemForSubview(self, trailing);
    double leadingMinimum = leadingItem != nil &&
        ![leadingItem _isEffectivelyCollapsed] ? leadingItem.minimumThickness : 0.0;
    double trailingMinimum = trailingItem != nil &&
        ![trailingItem _isEffectivelyCollapsed] ?
        trailingItem.minimumThickness : 0.0;
    id owner = objc_getAssociatedObject(self, &NSSplitViewOwnerKey);
    if ([owner respondsToSelector:
            @selector(minimumThicknessForInlineSidebars)]) {
        double inlineMinimum = fmax(0.0,
            [owner minimumThicknessForInlineSidebars]);
        if (leadingItem.isSidebar)
            leadingMinimum = fmax(leadingMinimum, inlineMinimum);
        if (trailingItem.isSidebar)
            trailingMinimum = fmax(trailingMinimum, inlineMinimum);
    }
    double minDelta = leadingMinimum -
        (vertical ? leadingFrame.size.width : leadingFrame.size.height);
    double maxDelta = trailingLength - trailingMinimum;
    if (leadingItem != nil && isfinite(leadingItem.maximumThickness))
        maxDelta = fmin(maxDelta, leadingItem.maximumThickness -
            (vertical ? leadingFrame.size.width : leadingFrame.size.height));
    if (trailingItem != nil && isfinite(trailingItem.maximumThickness))
        minDelta = fmax(minDelta, (vertical ? trailingFrame.size.width :
            trailingFrame.size.height) - trailingItem.maximumThickness);
    delta = fmax(-((vertical ? leadingFrame.size.width : leadingFrame.size.height)),
        fmin(trailingLength, delta));
    delta = fmax(minDelta, fmin(maxDelta, delta));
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
    if (delta == 0.0)
        return;
    SEL willResizeSelector = @selector(splitViewWillResizeSubviews:);
    if ([delegate respondsToSelector:willResizeSelector])
        [delegate splitViewWillResizeSubviews:self];
    [leading setFrame:leadingFrame];
    [trailing setFrame:trailingFrame];
    SEL didResizeSelector = @selector(splitViewDidResizeSubviews:);
    if ([delegate respondsToSelector:didResizeSelector])
        [delegate splitViewDidResizeSubviews:self];
    [self _saveDividerPositions];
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

    NSUInteger count = _arrangedSubviews.count;
    for (NSUInteger index = 0; index + 1 < count; index++) {
        NSRect drawnRect = [self dividerRectAtIndex:(long long)index];
        NSRect effectiveRect = drawnRect;
        id<NSSplitViewDelegate> delegate = self.delegate;
        SEL hideSelector =
            @selector(splitView:shouldHideDividerAtIndex:);
        if ([delegate respondsToSelector:hideSelector] &&
            [(id<NSSplitViewDelegate>)delegate splitView:self
                shouldHideDividerAtIndex:(long long)index])
            continue;
        SEL effectiveRectSelector =
            @selector(splitView:effectiveRect:forDrawnRect:ofDividerAtIndex:);
        if ([delegate respondsToSelector:effectiveRectSelector]) {
            NSRect proposed = [delegate splitView:self
                effectiveRect:effectiveRect forDrawnRect:drawnRect
                ofDividerAtIndex:(long long)index];
            if (isfinite(proposed.origin.x) && isfinite(proposed.origin.y) &&
                isfinite(proposed.size.width) && isfinite(proposed.size.height) &&
                proposed.size.width > 0.0 && proposed.size.height > 0.0)
                effectiveRect = proposed;
        }
        if (point.x >= effectiveRect.origin.x &&
            point.y >= effectiveRect.origin.y &&
            point.x < effectiveRect.origin.x + effectiveRect.size.width &&
            point.y < effectiveRect.origin.y + effectiveRect.size.height)
            return self;
    }
    return hit;
}

- (void)mouseDown:(NSEvent *)event
{
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    long long dividerIndex = -1;
    id delegate = self.delegate;
    SEL hideSelector = @selector(splitView:shouldHideDividerAtIndex:);
    for (NSUInteger index = 0; index + 1 < _arrangedSubviews.count; index++) {
        if ([delegate respondsToSelector:hideSelector] &&
            [(id<NSSplitViewDelegate>)delegate splitView:self
                shouldHideDividerAtIndex:(long long)index])
            continue;
        NSRect rect = [self dividerRectAtIndex:(long long)index];
        double slop = 4.0;
        if (self.isVertical) {
            rect.origin.x -= slop;
            rect.size.width += 2.0 * slop;
        } else {
            rect.origin.y -= slop;
            rect.size.height += 2.0 * slop;
        }
        if (point.x >= rect.origin.x && point.x <= NSMaxX(rect) &&
            point.y >= rect.origin.y && point.y <= NSMaxY(rect)) {
            dividerIndex = (long long)index;
            break;
        }
    }
    if (dividerIndex < 0) {
        [super mouseDown:event];
        return;
    }

    if (event.clickCount > 1) {
        SEL doubleClick = @selector(splitView:doubleClickedOnDividerAtIndex:);
        if ([delegate respondsToSelector:doubleClick] &&
            ((BOOL (*)(id, SEL, id, long long))objc_msgSend)(
                delegate, doubleClick, self, dividerIndex))
            return;
        return;
    }

    NSWindow *window = self.window;
    if (window == nil)
        return;
    for (;;) {
        NSEvent *next = [[NSApplication sharedApplication]
            nextEventMatchingMask:NSEventMaskAny untilDate:nil
            inMode:@"NSDefaultRunLoopMode" dequeue:YES];
        if (next == nil || next.type == NSEventTypeLeftMouseUp)
            break;
        if (next.type != NSEventTypeLeftMouseDragged)
            continue;
        NSPoint dragged = [self convertPoint:next.locationInWindow fromView:nil];
        double position = self.isVertical ? dragged.x : dragged.y;
        if (isfinite(position))
            [self setPosition:position ofDividerAtIndex:dividerIndex];
    }
}

- (signed char)mouseDownCanMoveWindow { return NO; }

@end
