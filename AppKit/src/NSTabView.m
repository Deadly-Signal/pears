// SPDX-License-Identifier: MIT
#import <AppKit/NSTabView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSEvent.h>
#import <objc/runtime.h>
#import <objc/message.h>

@interface NSString (PearsNSTabViewDrawing)
- (NSSize)sizeWithAttributes:(NSDictionary *)attributes;
- (void)drawAtPoint:(NSPoint)point withAttributes:(NSDictionary *)attributes;
@end

static char PearsTabViewItemsKey;
static char PearsTabViewSelectedKey;
static char PearsTabViewSelectionGenerationKey;
static char PearsTabViewUsesSegmentedControlKey;
static char PearsTabViewRectCacheKey;
static NSRect PearsTabRectForItem(NSTabView *tabView, NSTabViewItem *item)
{
    (void)tabView;
    NSValue *value = objc_getAssociatedObject(item, &PearsTabViewRectCacheKey);
    return value != nil ? value.rectValue : NSZeroRect;
}

static void PearsTabSetRectForItem(NSTabViewItem *item, NSRect rect)
{
    objc_setAssociatedObject(item, &PearsTabViewRectCacheKey,
        [NSValue valueWithRect:rect], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static unsigned long long PearsTabViewSelectionGeneration(NSTabView *tabView)
{
    NSNumber *generation = objc_getAssociatedObject(tabView,
        &PearsTabViewSelectionGenerationKey);
    return generation.unsignedLongLongValue;
}

static void PearsTabViewAdvanceSelectionGeneration(NSTabView *tabView)
{
    objc_setAssociatedObject(tabView, &PearsTabViewSelectionGenerationKey,
        @(PearsTabViewSelectionGeneration(tabView) + 1),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSTabView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _tabViewItems = [[NSArray alloc] init];
        _drawsBackground = 1;
        _endTabWidth = 6;
        _maxOverlap = 2;
    }
    return self;
}

- (NSArray<NSTabViewItem *> *)tabViewItems
{
    return objc_getAssociatedObject(self, &PearsTabViewItemsKey) ?: @[];
}

- (void)setTabViewItems:(NSArray<NSTabViewItem *> *)items
{
    NSArray *previousItems = self.tabViewItems;
    NSUInteger previousCount = previousItems.count;
    NSTabViewItem *oldSelection = _selectedTabViewItem;
    NSUInteger oldSelectionIndex = [previousItems indexOfObjectIdenticalTo:oldSelection];
    NSMutableArray *replacement = [[NSMutableArray alloc] init];
    for (id item in items ?: @[]) {
        if (![item isKindOfClass:[NSTabViewItem class]])
            continue;
        NSTabViewItem *tabItem = (NSTabViewItem *)item;
        if ((tabItem.tabView == nil || tabItem.tabView == self) &&
            ![replacement containsObject:tabItem])
            [replacement addObject:tabItem];
    }

    for (NSTabViewItem *item in previousItems) {
        if (![replacement containsObject:item]) {
            if (item.view.superview == self)
                [item.view removeFromSuperview];
            [item _setTabView:nil];
        }
    }
    for (NSTabViewItem *item in replacement)
        [item _setTabView:self];

    NSArray *copied = [replacement copy];
    _tabViewItems = copied;
    objc_setAssociatedObject(self, &PearsTabViewItemsKey, copied,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (oldSelection != nil && [copied indexOfObjectIdenticalTo:oldSelection] != NSNotFound) {
        // Reordering the collection does not itself change the selected item.
    } else if (copied.count == 0) {
        [self selectTabViewItem:nil];
    } else {
        NSUInteger start = oldSelectionIndex == NSNotFound ? 0 :
            MIN(oldSelectionIndex, copied.count - 1);
        NSTabViewItem *candidate = nil;
        for (NSUInteger offset = 0; offset < copied.count; offset++) {
            NSTabViewItem *item = copied[(start + offset) % copied.count];
            if (item.isTabEnabled) {
                candidate = item;
                break;
            }
        }
        [self selectTabViewItem:candidate];
    }
    if (oldSelection != nil &&
        [copied indexOfObjectIdenticalTo:oldSelection] == NSNotFound &&
        self.selectedTabViewItem == oldSelection)
        [self selectTabViewItem:nil];
    if (_focusedTabViewItem != nil &&
        [copied indexOfObjectIdenticalTo:_focusedTabViewItem] == NSNotFound) {
        NSTabViewItem *replacementFocus = self.selectedTabViewItem;
        if (replacementFocus == nil) {
            for (NSTabViewItem *candidate in copied) {
                if (candidate.isTabEnabled) {
                    replacementFocus = candidate;
                    break;
                }
            }
        }
        _focusedTabViewItem = replacementFocus;
    }
    [self setNeedsDisplay:YES];
    if (previousCount != copied.count) {
        id<NSTabViewDelegate> delegate = self.delegate;
        if (_delegateRespondTo.didChangeNumberOfTabViewItems)
            [delegate tabViewDidChangeNumberOfTabViewItems:self];
    }
}

- (long long)numberOfTabViewItems { return (long long)self.tabViewItems.count; }
- (NSTabViewItem *)selectedTabViewItem { return _selectedTabViewItem; }
- (NSTabViewItem *)tabViewItemAtIndex:(long long)index
{
    NSArray *items = self.tabViewItems;
    return index >= 0 && (unsigned long long)index < items.count ?
        items[(NSUInteger)index] : nil;
}
- (long long)indexOfTabViewItem:(NSTabViewItem *)item
{
    NSUInteger index = [self.tabViewItems indexOfObjectIdenticalTo:item];
    return index == NSNotFound ? -1 : (long long)index;
}
- (long long)indexOfTabViewItemWithIdentifier:(id)identifier
{
    if (identifier == nil) return -1;
    NSArray *items = self.tabViewItems;
    for (NSUInteger i = 0; i < items.count; i++) {
        NSTabViewItem *item = items[i];
        if ([item.identifier isEqual:identifier]) return (long long)i;
    }
    return -1;
}
- (void)addTabViewItem:(NSTabViewItem *)item
{
    [self insertTabViewItem:item atIndex:self.numberOfTabViewItems];
}
- (void)insertTabViewItem:(NSTabViewItem *)item atIndex:(long long)index
{
    NSUInteger count = self.tabViewItems.count;
    if (item == nil || index < 0 || (unsigned long long)index > count ||
        [self indexOfTabViewItem:item] >= 0 ||
        (item.tabView != nil && item.tabView != self)) return;
    NSMutableArray *items = [self.tabViewItems mutableCopy];
    [items insertObject:item atIndex:(NSUInteger)index];
    [self setTabViewItems:items];
}
- (void)removeTabViewItem:(NSTabViewItem *)item
{
    long long index = [self indexOfTabViewItem:item];
    if (index < 0) return;
    BOOL removesSelection = item == self.selectedTabViewItem;
    BOOL removesFocus = item == _focusedTabViewItem;
    NSMutableArray *items = [self.tabViewItems mutableCopy];
    [items removeObjectAtIndex:(NSUInteger)index];
    [self setTabViewItems:items];
    if (removesSelection && self.selectedTabViewItem == nil) {
        NSArray *remainingItems = self.tabViewItems;
        NSUInteger start = MIN((NSUInteger)index, remainingItems.count);
        NSTabViewItem *fallback = nil;
        for (NSUInteger offset = 0; offset < remainingItems.count; offset++) {
            NSTabViewItem *candidate =
                remainingItems[(start + offset) % remainingItems.count];
            if (candidate.isTabEnabled) {
                fallback = candidate;
                break;
            }
        }
        [self selectTabViewItem:fallback];
    }
    if (removesFocus) {
        _focusedTabViewItem = self.selectedTabViewItem;
        if (_focusedTabViewItem == nil) {
            for (NSTabViewItem *candidate in self.tabViewItems) {
                if (candidate.isTabEnabled) {
                    _focusedTabViewItem = candidate;
                    break;
                }
            }
        }
        [self setNeedsDisplay:YES];
    }
}

- (void)selectTabViewItem:(NSTabViewItem *)item
{
    if (item != nil && [self indexOfTabViewItem:item] < 0) return;
    if (item != nil && !item.isTabEnabled) return;
    NSTabViewItem *old = _selectedTabViewItem;
    if (old == item) return;
    PearsTabViewAdvanceSelectionGeneration(self);
    unsigned long long generation = PearsTabViewSelectionGeneration(self);
    id<NSTabViewDelegate> delegate = _delegate;
    if (item != nil && _delegateRespondTo.shouldSelectTabViewItem &&
        ![delegate tabView:self shouldSelectTabViewItem:item]) return;
    if (_delegateRespondTo.willSelectTabViewItem)
        [delegate tabView:self willSelectTabViewItem:item];

    // Delegate code may synchronously select another item or mutate the item
    // list. Do not let this transition overwrite newer state.
    if (PearsTabViewSelectionGeneration(self) != generation ||
        (item != nil && [self indexOfTabViewItem:item] < 0) ||
        (item != nil && !item.isTabEnabled))
        return;
    if (old.view.superview == self) [old.view removeFromSuperview];
    _selectedTabViewItem = item;
    objc_setAssociatedObject(self, &PearsTabViewSelectedKey, item,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (item.view != nil) {
        item.view.frame = self.contentRect;
        [self addSubview:item.view];
    }
    _focusedTabViewItem = item;
    [self setNeedsDisplay:YES];
    delegate = _delegate;
    if (_delegateRespondTo.didSelectTabViewItem)
        [delegate tabView:self didSelectTabViewItem:item];
}

- (NSFont *)font { return _font; }
- (void)setFont:(NSFont *)font
{
    if (_font == font) return;
    _font = font;
    [self setNeedsDisplay:YES];
}

- (unsigned long long)controlSize { return _flags.controlSize; }
- (void)setControlSize:(unsigned long long)size
{
    unsigned int normalized = (unsigned int)MIN(size, 3);
    if (_flags.controlSize == normalized) return;
    _flags.controlSize = normalized;
    _flags.needsLayout = 1;
    [self setNeedsDisplay:YES];
}

- (unsigned long long)controlTint { return _flags.controlTint; }
- (void)setControlTint:(unsigned long long)tint
{
    unsigned int normalized = (unsigned int)MIN(tint, 7);
    if (_flags.controlTint == normalized) return;
    _flags.controlTint = normalized;
    [self setNeedsDisplay:YES];
}
- (void)selectTabViewItemAtIndex:(long long)index
{
    if (index < 0) { [self selectTabViewItem:nil]; return; }
    NSTabViewItem *item = [self tabViewItemAtIndex:index];
    if (item != nil) [self selectTabViewItem:item];
}
- (void)selectTabViewItemWithIdentifier:(id)identifier
{
    long long index = [self indexOfTabViewItemWithIdentifier:identifier];
    if (index >= 0) [self selectTabViewItemAtIndex:index];
}
- (void)selectFirstTabViewItem:(id)sender { (void)sender; [self selectTabViewItemAtIndex:0]; }
- (void)selectLastTabViewItem:(id)sender { (void)sender; [self selectTabViewItemAtIndex:self.numberOfTabViewItems - 1]; }
- (void)selectNextTabViewItem:(id)sender
{
    (void)sender;
    long long count = self.numberOfTabViewItems;
    if (count == 0) return;
    long long start = [self indexOfTabViewItem:self.selectedTabViewItem];
    for (long long step = 1; step <= count; step++) {
        NSTabViewItem *item = [self tabViewItemAtIndex:(start + step + count) % count];
        if (item.isTabEnabled) {
            [self selectTabViewItem:item]; return;
        }
    }
}
- (void)selectPreviousTabViewItem:(id)sender
{
    (void)sender;
    long long count = self.numberOfTabViewItems;
    if (count == 0) return;
    long long start = [self indexOfTabViewItem:self.selectedTabViewItem];
    for (long long step = 1; step <= count; step++) {
        NSTabViewItem *item = [self tabViewItemAtIndex:(start - step + count * 2) % count];
        if (item.isTabEnabled) {
            [self selectTabViewItem:item]; return;
        }
    }
}

- (void)_keyboardNavigateToTabAtIndex:(long long)index
{
    NSTabViewItem *item = [self tabViewItemAtIndex:index];
    if (item == nil || !item.isTabEnabled) return;
    if (_focusedTabViewItem == item) return;
    _focusedTabViewItem = item;
    [self setNeedsDisplay:YES];
}

- (void)_keyboardNavigateToTabByDelta:(long long)delta
{
    NSArray *items = self.tabViewItems;
    NSUInteger count = items.count;
    if (count == 0 || delta == 0) return;
    NSUInteger start = [items indexOfObjectIdenticalTo:_focusedTabViewItem];
    if (start == NSNotFound)
        start = [items indexOfObjectIdenticalTo:self.selectedTabViewItem];
    if (start == NSNotFound) start = delta > 0 ? count - 1 : 0;
    NSUInteger stride = delta > 0 ? 1 : count - 1;
    for (NSUInteger step = 1; step <= count; step++) {
        NSUInteger index = (start + (stride * step) % count) % count;
        NSTabViewItem *item = items[index];
        if (item.isTabEnabled) {
            [self _keyboardNavigateToTabAtIndex:(long long)index];
            return;
        }
    }
}

- (void)_keyboardNavigateDoSelectOfFocusItem:(NSTabViewItem *)item
{
    NSTabViewItem *focusItem = item ?: _focusedTabViewItem;
    if (focusItem != nil && [self indexOfTabViewItem:focusItem] >= 0 &&
        focusItem.isTabEnabled)
        [self selectTabViewItem:focusItem];
}

- (void)layout
{
    [super layout];
    NSArray<NSTabViewItem *> *items = self.tabViewItems;
    BOOL horizontal = self.tabPosition != 3 && self.tabPosition != 4;
    NSRect bounds = self.bounds;
    CGFloat tabHeight = _tabHeight > 0 ? _tabHeight : 24.0;
    if (self.tabViewType != 0 || self.usesSegmentedControl)
        tabHeight = 0;
    CGFloat cursor = horizontal ? NSMinX(bounds) + 2 : NSMinY(bounds) + 2;
    CGFloat limit = horizontal ? NSMaxX(bounds) - 2 : NSMaxY(bounds) - 2;
    for (NSTabViewItem *item in items) {
        CGFloat extent = MAX(28.0, (CGFloat)item.label.length * 7.0 + 22.0);
        extent = MIN(extent, MAX(0, limit - cursor));
        NSRect rect = horizontal
            ? NSMakeRect(cursor, self.isFlipped ? NSMinY(bounds) :
                NSMaxY(bounds) - tabHeight, extent, tabHeight)
            : NSMakeRect(self.tabPosition == 3 ? NSMinX(bounds) :
                NSMaxX(bounds) - tabHeight, cursor, tabHeight, extent);
        PearsTabSetRectForItem(item, rect);
        cursor += MAX(0, extent - (CGFloat)MAX(0, _maxOverlap));
    }
    _flags.needsLayout = 0;
    NSView *selectedView = self.selectedTabViewItem.view;
    if (selectedView != nil && selectedView.superview == self)
        selectedView.frame = self.contentRect;
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSRect bounds = self.bounds;
    if (_drawsBackground) {
        [[NSColor controlBackgroundColor] setFill];
        NSRectFill(NSIntersectionRect(bounds, dirtyRect));
    }
    NSArray<NSTabViewItem *> *items = self.tabViewItems;
    if (self.tabViewType != 0 || self.usesSegmentedControl)
        return;

    // Tab rectangles are laid out in view coordinates. Draw the selected item
    // last so its edge visually joins the content pane.
    [self layout];
    for (NSUInteger pass = 0; pass < 2; pass++) {
        for (NSTabViewItem *item in items) {
            BOOL selected = item == self.selectedTabViewItem;
            if (selected != (pass == 1))
                continue;
            NSRect rect = PearsTabRectForItem(self, item);
            if (NSIsEmptyRect(NSIntersectionRect(rect, dirtyRect)))
                continue;
            NSColor *fill = item.color ?: (selected
                ? [NSColor windowBackgroundColor] : [NSColor controlBackgroundColor]);
            [fill setFill];
            NSRectFill(rect);
            [[NSColor grayColor] setStroke];
            NSFrameRect(rect);

            NSImage *image = item.image;
            CGFloat imageWidth = image != nil ? MIN(16.0, image.size.width) : 0.0;
            CGFloat textLeft = NSMinX(rect) + 8.0;
            if (image != nil && imageWidth > 0.0) {
                NSRect imageRect = NSMakeRect(textLeft,
                    NSMinY(rect) + (rect.size.height - MIN(16.0, image.size.height)) / 2.0,
                    imageWidth, MIN(16.0, image.size.height));
                [image drawInRect:imageRect fromRect:NSZeroRect
                       operation:NSCompositeSourceOver
                        fraction:item.isTabEnabled ? 1.0 : 0.45];
                textLeft = NSMaxX(imageRect) + 4.0;
            }
            NSColor *textColor = item.isTabEnabled ? [NSColor controlTextColor]
                                                   : [NSColor disabledControlTextColor];
            [textColor set];
            NSSize labelSize = [item.label sizeWithAttributes:nil];
            CGFloat available = MAX(0.0, NSMaxX(rect) - textLeft - 6.0);
            NSPoint labelOrigin = NSMakePoint(textLeft,
                NSMinY(rect) + (rect.size.height - labelSize.height) / 2.0);
            if (self.allowsTruncatedLabels && labelSize.width > available)
                labelOrigin.x = MAX(textLeft, NSMaxX(rect) - labelSize.width - 6.0);
            [item.label drawAtPoint:labelOrigin withAttributes:nil];

            if (item == _focusedTabViewItem) {
                [[NSColor selectedControlColor] setStroke];
                NSFrameRect(NSInsetRect(rect, 3.0, 3.0));
            }
        }
    }
}

- (NSView *)hitTest:(NSPoint)point
{
    for (NSTabViewItem *item in self.tabViewItems.reverseObjectEnumerator) {
        if (NSPointInRect(point, PearsTabRectForItem(self, item)))
            return self;
    }
    return [super hitTest:point];
}

- (void)mouseDown:(NSEvent *)event
{
    [self layout];
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    for (NSTabViewItem *item in self.tabViewItems) {
        if (NSPointInRect(point, PearsTabRectForItem(self, item))) {
            _pressedTabViewItem = item;
            _focusedTabViewItem = item;
            [self selectTabViewItem:item];
            _pressedTabViewItem = nil;
            return;
        }
    }
    [super mouseDown:event];
}

- (signed char)usesSegmentedControl
{
    return [objc_getAssociatedObject(self, &PearsTabViewUsesSegmentedControlKey)
        boolValue];
}

- (void)setUsesSegmentedControl:(signed char)value
{
    BOOL enabled = value != 0;
    if (self.usesSegmentedControl == enabled) return;
    objc_setAssociatedObject(self, &PearsTabViewUsesSegmentedControlKey,
        @(enabled), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _flags.needsLayout = 1;
    [self setNeedsDisplay:YES];
}

- (void)takeSelectedTabViewItemFromSender:(id)sender
{
    if ([sender respondsToSelector:@selector(selectedSegment)]) {
        NSInteger (*sendSelectedSegment)(id, SEL) =
            (NSInteger (*)(id, SEL))objc_msgSend;
        NSInteger segment = sendSelectedSegment(sender,
            @selector(selectedSegment));
        [self selectTabViewItemAtIndex:(long long)segment];
        return;
    }
    if ([sender respondsToSelector:@selector(tag)]) {
        NSInteger (*sendTag)(id, SEL) = (NSInteger (*)(id, SEL))objc_msgSend;
        NSInteger index = sendTag(sender, @selector(tag));
        [self selectTabViewItemAtIndex:(long long)index];
    }
}

- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value
{
    id<NSTabViewDelegate> delegate = value;
    _delegate = delegate;
    _delegateRespondTo.shouldSelectTabViewItem =
        [delegate respondsToSelector:@selector(tabView:shouldSelectTabViewItem:)];
    _delegateRespondTo.willSelectTabViewItem =
        [delegate respondsToSelector:@selector(tabView:willSelectTabViewItem:)];
    _delegateRespondTo.didSelectTabViewItem =
        [delegate respondsToSelector:@selector(tabView:didSelectTabViewItem:)];
    _delegateRespondTo.didChangeNumberOfTabViewItems =
        [delegate respondsToSelector:
            @selector(tabViewDidChangeNumberOfTabViewItems:)];
}

- (void)_tabViewItem:(NSTabViewItem *)item didReplaceView:(NSView *)oldView
             withView:(NSView *)newView
{
    if (item != self.selectedTabViewItem) return;
    if (oldView != newView && oldView.superview == self)
        [oldView removeFromSuperview];
    if (newView != nil && newView.superview != self)
        [self addSubview:newView];
    if (newView != nil)
        newView.frame = self.contentRect;
    [self setNeedsDisplay:YES];
}
- (unsigned long long)tabViewType { return _typeFlags.tabViewBorderType; }
- (void)setTabViewType:(unsigned long long)value
{
    // Tahoe stores the tab-view type in the three-bit border-type field.
    // Clamp invalid public values rather than allowing high bits to alias.
    unsigned int normalized = (unsigned int)MIN(value, 7);
    if (_typeFlags.tabViewBorderType == normalized) return;
    _typeFlags.tabViewBorderType = normalized;
    _flags.needsLayout = 1;
    [self setNeedsDisplay:YES];
}
- (unsigned long long)tabPosition { return _typeFlags.tabPosition; }
- (void)setTabPosition:(unsigned long long)value
{
    unsigned int normalized = (unsigned int)(value & 0x1f);
    if (_typeFlags.tabPosition == normalized) return;
    _typeFlags.tabPosition = normalized;
    _flags.needsLayout = 1;
    [self setNeedsDisplay:YES];
}
- (unsigned long long)tabViewBorderType { return _typeFlags.tabViewBorderType; }
- (void)setTabViewBorderType:(unsigned long long)value
{
    unsigned int normalized = (unsigned int)(value & 0x7);
    if (_typeFlags.tabViewBorderType == normalized) return;
    _typeFlags.tabViewBorderType = normalized;
    _flags.needsLayout = 1;
    [self setNeedsDisplay:YES];
}
- (signed char)allowsTruncatedLabels { return _allowTruncatedLabels; }
- (void)setAllowsTruncatedLabels:(signed char)value { _allowTruncatedLabels = value != 0; }
- (signed char)drawsBackground { return _drawsBackground; }
- (void)setDrawsBackground:(signed char)value { _drawsBackground = value != 0; [self setNeedsDisplay:YES]; }
- (NSRect)contentRect
{
    NSRect rect = self.bounds;
    if (self.tabViewType == 5)
        return NSInsetRect(rect, 1, 1);
    if (self.tabViewType != 0)
        return rect;

    double tabHeight = _tabHeight;
    if (tabHeight <= 0)
        tabHeight = [self isFlipped] ? 2 : 2;

    // Tahoe's plain tab style reserves the tab strip at the top of the
    // content area; the bezel contributes one point on each side and bottom.
    rect.origin.x += 1;
    rect.size.width = MAX(0, rect.size.width - 2);
    if (_typeFlags.tabPosition == 1 || _typeFlags.tabPosition == 2) {
        rect.origin.y += tabHeight + 1;
        rect.size.height = MAX(0, rect.size.height - tabHeight - 2);
    } else if (_typeFlags.tabPosition == 3 || _typeFlags.tabPosition == 4) {
        rect.size.height = MAX(0, rect.size.height - tabHeight - 2);
        if (![self isFlipped])
            rect.origin.y += 1;
    } else {
        rect.origin.y += 1;
        rect.size.height = MAX(0, rect.size.height - 2);
    }
    return rect;
}

- (NSSize)minimumSize
{
    // Tahoe's minimum-size path aggregates per-item minimum label widths,
    // accounting for overlap between adjacent tabs. The native text-cell
    // metrics are not available in this layer yet, so use the configured font
    // size as a conservative label-height metric and each label's character
    // count as a width lower bound.
    double tabHeight = 0;
    double tabWidth = 0;
    if (self.tabViewType == 0) {
        double fontHeight = _font != nil ? _font.pointSize : 13;
        double controlScale = _flags.controlSize == 0 ? 1.0 :
            (_flags.controlSize == 1 ? 0.9 :
             (_flags.controlSize == 2 ? 0.8 : 0.7));
        tabHeight = _tabHeight > 0 ? _tabHeight :
            MAX(18, ceil(fontHeight * controlScale + 8));
        NSArray *items = self.tabViewItems;
        for (NSTabViewItem *item in items) {
            NSUInteger characters = item.label.length;
            double labelWidth = (double)characters * fontHeight *
                controlScale * 0.5;
            tabWidth += MAX(24, labelWidth + 20);
        }
        if (items.count > 1)
            tabWidth -= MIN(tabWidth, (double)(items.count - 1) *
                (double)MAX(0, _maxOverlap));
        tabHeight += 2;
    } else if (self.tabViewType == 5) {
        tabHeight = 40;
    }
    return NSMakeSize(MAX(2 + tabHeight, 2 + tabWidth),
                      2 + tabHeight);
}

// TODO: Replace approximate label widths and plain rectangles with CoreUI tab
// metrics, orientation-specific shapes, and native segmented-control rendering.
// TODO: Add delayed keyboard activation and animated content-view transitions.
@end
