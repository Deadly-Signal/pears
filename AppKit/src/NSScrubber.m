// SPDX-License-Identifier: MIT
#import <AppKit/NSScrubber.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSClipView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface PearsScrubberState : NSObject {
@public
    NSMutableArray *itemViews;
    NSInteger selectedIndex;
    NSInteger highlightedIndex;
    NSInteger cachedCount;
    NSInteger visibleFirstIndex;
    NSInteger visibleLastIndex;
    signed char floatsSelectionViews;
    signed char showsAdditionalContentIndicators;
    NSScrubberSelectionStyle *selectionStyle;
    NSScrubberSelectionStyle *selectionBackgroundStyle;
    NSScrubberSelectionStyle *selectionOverlayStyle;
}
@end
@implementation PearsScrubberState
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        itemViews = [[NSMutableArray alloc] init];
        selectedIndex = -1;
        highlightedIndex = -1;
        cachedCount = 0;
        visibleFirstIndex = -1;
        visibleLastIndex = -1;
    }
    return self;
}
@end

static char PearsScrubberStateKey;
static PearsScrubberState *PearsScrubberGetState(NSScrubber *scrubber, BOOL create)
{
    PearsScrubberState *state = objc_getAssociatedObject(scrubber, &PearsScrubberStateKey);
    if (state == nil && create) {
        state = [[PearsScrubberState alloc] init];
        objc_setAssociatedObject(scrubber, &PearsScrubberStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static NSInteger PearsScrubberCountFromDataSource(NSScrubber *scrubber)
{
    id source = scrubber.dataSource;
    SEL selector = @selector(numberOfItemsForScrubber:);
    if (![source respondsToSelector:selector])
        return 0;
    NSInteger (*sendCount)(id, SEL, id) =
        (NSInteger (*)(id, SEL, id))objc_msgSend;
    NSInteger count = sendCount(source, selector, scrubber);
    return MAX(0, count);
}

static void PearsScrubberNotifyVisibleRange(NSScrubber *scrubber,
                                             NSInteger first, NSInteger last)
{
    if (first < 0 || last < first)
        return;
    id delegate = scrubber.delegate;
    SEL selector = @selector(scrubber:didChangeVisibleRange:);
    if ([delegate respondsToSelector:selector]) {
        NSRange range = NSMakeRange((NSUInteger)first, (NSUInteger)(last - first + 1));
        void (*send)(id, SEL, id, NSRange) =
            (void (*)(id, SEL, id, NSRange))objc_msgSend;
        send(delegate, selector, scrubber, range);
    }
}

static NSUInteger PearsScrubberIndexesBefore(NSIndexSet *indexes, NSUInteger limit)
{
    NSUInteger count = 0;
    NSUInteger index = indexes.firstIndex;
    while (index != NSNotFound && index < limit) {
        ++count;
        index = [indexes indexGreaterThanIndex:index];
    }
    return count;
}

@implementation NSScrubber
- (instancetype)initWithFrame:(NSRect)frame
{
    return [self initWithFrame:frame scrubberLayout:[[NSScrubberFlowLayout alloc] init]];
}
- (instancetype)initWithFrame:(NSRect)frame scrubberLayout:(NSScrubberLayout *)layout
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        (void)PearsScrubberGetState(self, YES);
        _mode = 0;
        _itemAlignment = 0;
        _continuous = 0;
        _showsArrowButtons = 0;
        [self setScrubberLayout:layout];
    }
    return self;
}
- (id<NSScrubberDataSource>)dataSource { return _dataSource; }
- (void)setDataSource:(id<NSScrubberDataSource>)value { _dataSource = value; }
- (id<NSScrubberDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSScrubberDelegate>)value { _delegate = value; }
- (NSScrubberLayout *)scrubberLayout
{
    return objc_getAssociatedObject(self, @selector(scrubberLayout));
}
- (void)setScrubberLayout:(NSScrubberLayout *)layout
{
    NSScrubberLayout *old = self.scrubberLayout;
    if (old == layout)
        return;
    [old _setScrubber:nil];
    objc_setAssociatedObject(self, @selector(scrubberLayout), layout,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [layout _setScrubber:self];
    [self setNeedsLayout:YES];
}
- (NSInteger)numberOfItems { return PearsScrubberGetState(self, YES)->cachedCount; }
- (NSInteger)selectedIndex { return PearsScrubberGetState(self, YES)->selectedIndex; }
- (NSInteger)selectedItemIndex { return self.selectedIndex; }
- (void)setSelectedItemIndex:(NSInteger)index { self.selectedIndex = index; }
- (NSInteger)selectionIndex { return self.selectedIndex; }
- (NSInteger)highlightedIndex { return PearsScrubberGetState(self, YES)->highlightedIndex; }
- (void)setSelectedIndex:(NSInteger)index { [self setSelectedIndex:index animated:NO]; }
- (void)setSelectionIndex:(NSInteger)index { self.selectedIndex = index; }
- (void)setSelectedIndex:(NSInteger)index animated:(signed char)animated
{
    PearsScrubberState *state = PearsScrubberGetState(self, YES);
    if (index < -1 || index >= state->cachedCount)
        index = -1;
    if (state->selectedIndex == index)
        return;
    state->selectedIndex = index;
    [self setNeedsLayout:YES];
    if (animated && index >= 0)
        [self scrollItemAtIndex:index toAlignment:self.itemAlignment animated:YES];
    id delegate = self.delegate;
    SEL selector = @selector(scrubber:didSelectItemAtIndex:);
    if ([delegate respondsToSelector:selector]) {
        void (*send)(id, SEL, id, NSInteger) = (void (*)(id, SEL, id, NSInteger))objc_msgSend;
        send(delegate, selector, self, index);
    }
}
- (NSInteger)mode { return _mode; }
- (void)setMode:(NSInteger)value { _mode = value; [self setNeedsLayout:YES]; }
- (NSInteger)itemAlignment { return _itemAlignment; }
- (void)setItemAlignment:(NSInteger)value { _itemAlignment = value; }
- (signed char)isContinuous { return _continuous; }
- (void)setContinuous:(signed char)value { _continuous = value != 0; }
- (signed char)floatsSelectionViews { return PearsScrubberGetState(self, YES)->floatsSelectionViews; }
- (void)setFloatsSelectionViews:(signed char)value
{
    PearsScrubberGetState(self, YES)->floatsSelectionViews = value != 0;
    [self setNeedsLayout:YES];
}
- (NSScrubberSelectionStyle *)selectionStyle
{
    return PearsScrubberGetState(self, YES)->selectionStyle;
}
- (void)setSelectionStyle:(NSScrubberSelectionStyle *)value
{
    PearsScrubberGetState(self, YES)->selectionStyle = value;
    [self setNeedsLayout:YES];
}
- (NSScrubberSelectionStyle *)selectionBackgroundStyle
{
    return PearsScrubberGetState(self, YES)->selectionBackgroundStyle;
}
- (void)setSelectionBackgroundStyle:(NSScrubberSelectionStyle *)value
{
    PearsScrubberGetState(self, YES)->selectionBackgroundStyle = value;
    [self setNeedsLayout:YES];
}
- (NSScrubberSelectionStyle *)selectionOverlayStyle
{
    return PearsScrubberGetState(self, YES)->selectionOverlayStyle;
}
- (void)setSelectionOverlayStyle:(NSScrubberSelectionStyle *)value
{
    PearsScrubberGetState(self, YES)->selectionOverlayStyle = value;
    [self setNeedsLayout:YES];
}
- (signed char)showsArrowButtons { return _showsArrowButtons; }
- (void)setShowsArrowButtons:(signed char)value { _showsArrowButtons = value != 0; }
- (signed char)showsAdditionalContentIndicators
{
    return PearsScrubberGetState(self, YES)->showsAdditionalContentIndicators;
}
- (void)setShowsAdditionalContentIndicators:(signed char)value
{
    PearsScrubberGetState(self, YES)->showsAdditionalContentIndicators = value != 0;
}
- (NSColor *)backgroundColor { return _scrubberBackgroundColor; }
- (void)setBackgroundColor:(NSColor *)value
{
    NSColor *oldBackground = _scrubberBackgroundColor;
    if (oldBackground == value)
        return;
    _scrubberBackgroundColor = [value copy];
    [self setNeedsDisplay:YES];
}
- (NSView *)backgroundView { return _backgroundView; }
- (void)setBackgroundView:(NSView *)value
{
    if (_backgroundView == value)
        return;
    [_backgroundView removeFromSuperview];
    _backgroundView = value;
    if (value != nil)
        [self addSubview:value];
    [self setNeedsLayout:YES];
}
- (NSScrubberItemView *)itemViewForItemAtIndex:(NSInteger)index
{
    PearsScrubberState *state = PearsScrubberGetState(self, YES);
    if (index < 0 || index >= state->cachedCount)
        return nil;
    while ((NSInteger)state->itemViews.count <= index)
        [state->itemViews addObject:[NSNull null]];
    id stored = state->itemViews[(NSUInteger)index];
    if (stored != [NSNull null])
        return stored;
    id source = self.dataSource;
    SEL selector = @selector(scrubber:viewForItemAtIndex:);
    if (![source respondsToSelector:selector])
        return nil;
    id (*sendView)(id, SEL, id, NSInteger) =
        (id (*)(id, SEL, id, NSInteger))objc_msgSend;
    NSScrubberItemView *view = sendView(source, selector, self, index);
    if (view != nil) {
        state->itemViews[(NSUInteger)index] = view;
        [self addSubview:view];
    }
    return view;
}
- (void)reloadData
{
    PearsScrubberState *state = PearsScrubberGetState(self, YES);
    for (id view in state->itemViews)
        if (view != [NSNull null])
            [view removeFromSuperview];
    [state->itemViews removeAllObjects];
    state->cachedCount = PearsScrubberCountFromDataSource(self);
    if (state->selectedIndex >= state->cachedCount)
        state->selectedIndex = -1;
    if (state->highlightedIndex >= state->cachedCount)
        state->highlightedIndex = -1;
    [self.scrubberLayout invalidateLayout];
    [self setNeedsLayout:YES];
}
- (void)insertItemAtIndex:(NSInteger)index
{
    NSIndexSet *indexes = [NSIndexSet indexSetWithIndex:(NSUInteger)MAX(0, index)];
    [self insertItemsAtIndexes:indexes];
}
- (void)insertItemsAtIndexes:(NSIndexSet *)indexes
{
    if (indexes.count == 0)
        return;
    PearsScrubberState *state = PearsScrubberGetState(self, YES);
    NSInteger newCount = PearsScrubberCountFromDataSource(self);
    NSMutableArray *updated = [[NSMutableArray alloc] init];
    for (NSInteger index = 0; index < newCount; ++index)
        [updated addObject:[NSNull null]];
    for (NSInteger oldIndex = 0; oldIndex < (NSInteger)state->itemViews.count; ++oldIndex) {
        id view = state->itemViews[(NSUInteger)oldIndex];
        if (view == [NSNull null])
            continue;
        NSUInteger shift = PearsScrubberIndexesBefore(indexes, (NSUInteger)oldIndex + 1);
        NSInteger newIndex = oldIndex + (NSInteger)shift;
        if (newIndex < newCount)
            updated[(NSUInteger)newIndex] = view;
        else
            [view removeFromSuperview];
    }
    NSInteger selected = state->selectedIndex, highlighted = state->highlightedIndex;
    state->itemViews = updated;
    state->cachedCount = newCount;
    if (selected >= 0 && selected < newCount)
        state->selectedIndex = selected + (NSInteger)PearsScrubberIndexesBefore(
            indexes, (NSUInteger)selected + 1);
    else
        state->selectedIndex = -1;
    if (highlighted >= 0 && highlighted < newCount)
        state->highlightedIndex = highlighted + (NSInteger)PearsScrubberIndexesBefore(
            indexes, (NSUInteger)highlighted + 1);
    else
        state->highlightedIndex = -1;
    [self.scrubberLayout invalidateLayout];
    [self setNeedsLayout:YES];
}
- (void)removeItemAtIndex:(NSInteger)index
{
    NSIndexSet *indexes = [NSIndexSet indexSetWithIndex:(NSUInteger)MAX(0, index)];
    [self removeItemsAtIndexes:indexes];
}
- (void)removeItemsAtIndexes:(NSIndexSet *)indexes
{
    if (indexes.count == 0)
        return;
    PearsScrubberState *state = PearsScrubberGetState(self, YES);
    NSInteger newCount = PearsScrubberCountFromDataSource(self);
    NSMutableArray *updated = [[NSMutableArray alloc] init];
    for (NSInteger index = 0; index < newCount; ++index)
        [updated addObject:[NSNull null]];
    for (NSInteger oldIndex = 0; oldIndex < (NSInteger)state->itemViews.count; ++oldIndex) {
        id view = state->itemViews[(NSUInteger)oldIndex];
        if (view == [NSNull null])
            continue;
        if ([indexes containsIndex:(NSUInteger)oldIndex]) {
            [view removeFromSuperview];
            continue;
        }
        NSUInteger removed = PearsScrubberIndexesBefore(indexes, (NSUInteger)oldIndex);
        NSInteger newIndex = oldIndex - (NSInteger)removed;
        if (newIndex >= 0 && newIndex < newCount)
            updated[(NSUInteger)newIndex] = view;
        else
            [view removeFromSuperview];
    }
    NSInteger selected = state->selectedIndex, highlighted = state->highlightedIndex;
    state->itemViews = updated;
    state->cachedCount = newCount;
    if (selected >= 0) {
        state->selectedIndex = [indexes containsIndex:(NSUInteger)selected] ? -1 :
            selected - (NSInteger)PearsScrubberIndexesBefore(indexes, (NSUInteger)selected);
        if (state->selectedIndex >= newCount)
            state->selectedIndex = -1;
    }
    if (highlighted >= 0) {
        state->highlightedIndex = [indexes containsIndex:(NSUInteger)highlighted] ? -1 :
            highlighted - (NSInteger)PearsScrubberIndexesBefore(indexes, (NSUInteger)highlighted);
        if (state->highlightedIndex >= newCount)
            state->highlightedIndex = -1;
    }
    [self.scrubberLayout invalidateLayout];
    [self setNeedsLayout:YES];
}
- (void)reloadItemAtIndex:(NSInteger)index
{
    [self reloadItemsAtIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)MAX(0, index)]];
}
- (void)reloadItemsAtIndexes:(NSIndexSet *)indexes
{
    PearsScrubberState *state = PearsScrubberGetState(self, YES);
    NSUInteger index = indexes.firstIndex;
    while (index != NSNotFound) {
        if (index < state->itemViews.count) {
            id view = state->itemViews[index];
            if (view != [NSNull null]) {
                [view removeFromSuperview];
                state->itemViews[index] = [NSNull null];
            }
        }
        index = [indexes indexGreaterThanIndex:index];
    }
    [self setNeedsLayout:YES];
}
- (void)layout
{
    [super layout];
    [self.backgroundView setFrame:self.bounds];
    [self.scrubberLayout _prepareLayoutIfNeeded];
    for (NSInteger index = 0; index < self.numberOfItems; ++index) {
        NSScrubberLayoutAttributes *attributes =
            [self.scrubberLayout layoutAttributesForItemAtIndex:index];
        if (attributes == nil || !NSIntersectsRect(self.bounds, attributes.frame))
            continue;
        NSScrubberItemView *view = [self itemViewForItemAtIndex:index];
        if (view == nil)
            continue;
        [view setFrame:attributes.frame];
        [view setAlphaValue:attributes.alpha];
        [view setSelected:index == self.selectedIndex];
        [view setHighlighted:index == self.highlightedIndex];
        [view applyLayoutAttributes:attributes];
    }
}
- (void)scrollItemAtIndex:(NSInteger)index toAlignment:(NSInteger)alignment
{
    [self scrollItemAtIndex:index toAlignment:alignment animated:NO];
}
- (void)scrollItemAtIndex:(NSInteger)index toAlignment:(NSInteger)alignment animated:(signed char)animated
{
    if (index < 0 || index >= self.numberOfItems)
        return;
    NSScrubberLayoutAttributes *attributes =
        [self.scrubberLayout layoutAttributesForItemAtIndex:index];
    if (attributes == nil)
        return;
    NSRect visible = self.scrubberLayout.visibleRect;
    NSRect item = attributes.frame;
    NSPoint origin = visible.origin;
    if (alignment == 1) {
        origin.x = NSMidX(item) - visible.size.width / 2.0;
        origin.y = NSMidY(item) - visible.size.height / 2.0;
    } else if (alignment == 2) {
        origin.x = NSMaxX(item) - visible.size.width;
        origin.y = NSMaxY(item) - visible.size.height;
    } else if (alignment == 3) {
        if (NSMinX(item) < NSMinX(visible))
            origin.x = NSMinX(item);
        else if (NSMaxX(item) > NSMaxX(visible))
            origin.x = NSMaxX(item) - visible.size.width;
        if (NSMinY(item) < NSMinY(visible))
            origin.y = NSMinY(item);
        else if (NSMaxY(item) > NSMaxY(visible))
            origin.y = NSMaxY(item) - visible.size.height;
    } else {
        origin = item.origin;
    }
    NSSize contentSize = self.scrubberLayout.scrubberContentSize;
    origin.x = fmax(0.0, fmin(origin.x, fmax(0.0, contentSize.width - visible.size.width)));
    origin.y = fmax(0.0, fmin(origin.y, fmax(0.0, contentSize.height - visible.size.height)));
    for (NSView *ancestor = self.superview; ancestor != nil; ancestor = ancestor.superview) {
        if (![ancestor isKindOfClass:[NSClipView class]])
            continue;
        NSClipView *clipView = (NSClipView *)ancestor;
        NSPoint clipOrigin = [self convertPoint:origin toView:clipView];
        if (animated) {
            id animator = ((id (*)(id, SEL))objc_msgSend)(clipView, sel_registerName("animator"));
            ((void (*)(id, SEL, NSPoint))objc_msgSend)(animator,
                @selector(setBoundsOrigin:), clipOrigin);
        } else {
            [clipView setBoundsOrigin:clipOrigin];
        }
        break;
    }
    [self setNeedsLayout:YES];
}
- (void)moveLeft:(id)sender { (void)sender; self.selectedIndex = self.selectedIndex <= 0 ? 0 : self.selectedIndex - 1; }
- (void)moveRight:(id)sender
{
    (void)sender;
    NSInteger next = self.selectedIndex + 1;
    if (next < self.numberOfItems)
        self.selectedIndex = next;
}
- (void)moveUp:(id)sender { [self moveLeft:sender]; }
- (void)moveDown:(id)sender { [self moveRight:sender]; }
- (void)mouseDown:(id)event
{
    NSPoint point = [self convertPoint:[(NSEvent *)event locationInWindow] fromView:nil];
    for (NSInteger index = 0; index < self.numberOfItems; ++index) {
        NSScrubberLayoutAttributes *attributes =
            [self.scrubberLayout layoutAttributesForItemAtIndex:index];
        if (attributes != nil && NSPointInRect(point, attributes.frame)) {
            PearsScrubberState *state = PearsScrubberGetState(self, YES);
            state->highlightedIndex = index;
            id delegate = self.delegate;
            SEL selector = @selector(scrubber:didHighlightItemAtIndex:);
            if ([delegate respondsToSelector:selector]) {
                void (*send)(id, SEL, id, NSInteger) =
                    (void (*)(id, SEL, id, NSInteger))objc_msgSend;
                send(delegate, selector, self, index);
            }
            self.selectedIndex = index;
            return;
        }
    }
}
- (id)accessibilityRoleAttribute { return @"AXList"; }
- (id)accessibilityChildrenAttribute
{
    NSMutableArray *children = [[NSMutableArray alloc] init];
    PearsScrubberState *state = PearsScrubberGetState(self, YES);
    for (NSInteger index = 0; index < (NSInteger)state->itemViews.count; ++index) {
        id view = state->itemViews[(NSUInteger)index];
        if (view != [NSNull null])
            [children addObject:view];
    }
    return children;
}
- (id)accessibilitySelectedChildrenAttribute
{
    NSScrubberItemView *view = [self itemViewForItemAtIndex:self.selectedIndex];
    return view == nil ? @[] : @[ view ];
}
- (id)accessibilityVisibleChildrenAttribute
{
    NSMutableArray *children = [[NSMutableArray alloc] init];
    PearsScrubberState *state = PearsScrubberGetState(self, YES);
    NSInteger first = -1, last = -1;
    NSRect visibleRect = self.scrubberLayout.visibleRect;
    for (NSInteger index = 0; index < (NSInteger)state->itemViews.count; ++index) {
        id view = state->itemViews[(NSUInteger)index];
        if (view == [NSNull null])
            continue;
        NSScrubberLayoutAttributes *attributes =
            [self.scrubberLayout layoutAttributesForItemAtIndex:index];
        if (attributes != nil && NSIntersectsRect(visibleRect, attributes.frame)) {
            [children addObject:view];
            if (first < 0)
                first = index;
            last = index;
        }
    }
    if (first != state->visibleFirstIndex || last != state->visibleLastIndex) {
        state->visibleFirstIndex = first;
        state->visibleLastIndex = last;
        PearsScrubberNotifyVisibleRange(self, first, last);
    }
    return children;
}
- (BOOL)accessibilityIsIgnored { return NO; }
@end
