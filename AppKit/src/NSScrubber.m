// SPDX-License-Identifier: MIT
#import <AppKit/NSScrubber.h>
#import <AppKit/NSEvent.h>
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
    (void)animated;
    PearsScrubberState *state = PearsScrubberGetState(self, YES);
    if (index < -1 || index >= state->cachedCount)
        index = -1;
    if (state->selectedIndex == index)
        return;
    state->selectedIndex = index;
    [self setNeedsLayout:YES];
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
    // TODO: Preserve surviving item views and apply indexed transition semantics.
    (void)indexes;
    [self reloadData];
}
- (void)removeItemAtIndex:(NSInteger)index
{
    NSIndexSet *indexes = [NSIndexSet indexSetWithIndex:(NSUInteger)MAX(0, index)];
    [self removeItemsAtIndexes:indexes];
}
- (void)removeItemsAtIndexes:(NSIndexSet *)indexes
{
    // TODO: Preserve surviving item views and apply indexed transition semantics.
    (void)indexes;
    [self reloadData];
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
    // TODO: Implement item-alignment modes and animated scrolling.
    (void)alignment;
    (void)animated;
    if (index < 0 || index >= self.numberOfItems)
        return;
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
    // TODO: Report only instantiated visible item views, not the full model.
    NSMutableArray *children = [[NSMutableArray alloc] init];
    for (NSInteger index = 0; index < self.numberOfItems; ++index) {
        id view = [self itemViewForItemAtIndex:index];
        if (view != nil)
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
    // TODO: Restrict children to the layout's visible range.
    return [self accessibilityChildrenAttribute];
}
- (BOOL)accessibilityIsIgnored { return NO; }
@end
