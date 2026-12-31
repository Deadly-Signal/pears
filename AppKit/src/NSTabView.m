// SPDX-License-Identifier: MIT
#import <AppKit/NSTabView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSSegmentedControl.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <AppKit/NSEvent.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>

@interface NSString (PearsNSTabViewDrawing)
- (NSSize)sizeWithAttributes:(NSDictionary *)attributes;
- (void)drawAtPoint:(NSPoint)point withAttributes:(NSDictionary *)attributes;
@end

static char PearsTabViewItemsKey;
static char PearsTabViewSelectedKey;
static char PearsTabViewSelectionGenerationKey;
static char PearsTabViewUsesSegmentedControlKey;
static char PearsTabViewRectCacheKey;
static char PearsTabViewPendingKeyboardItemKey;
static char PearsTabViewKeyboardGenerationKey;
static char PearsTabViewAnimatedSelectionKey;
static char PearsTabViewProviderKey;
static char PearsTabViewNativeSegmentedControlKey;

static id PearsTabViewProvider(NSTabView *tabView)
{
    id provider = objc_getAssociatedObject(tabView, &PearsTabViewProviderKey);
    if (provider != nil)
        return provider;
    // Private names and factory selectors differ between Tahoe builds. Accept
    // only provider instances that advertise a supported layout contract.
    // TODO: Verify these candidate names/selectors against the Tahoe 26 cache.
    NSArray *classes = @[@"_NSTabViewUIProvider", @"NSTabViewUIProvider",
        @"_NSTabViewSegmentedControlUIProvider",
        @"_NSTabViewControllerUIProvider", @"_NSTabViewSegmentedControlProvider"];
    NSArray *factories = @[@"providerForTabView:", @"UIProviderForTabView:",
        @"providerForView:", @"providerWithTabView:"];
    for (NSString *name in classes) {
        Class cls = NSClassFromString(name);
        if (cls == Nil)
            continue;
        for (NSString *factoryName in factories) {
            SEL factory = NSSelectorFromString(factoryName);
            if (![cls respondsToSelector:factory])
                continue;
            id candidate = ((id (*)(id, SEL, id))objc_msgSend)(cls, factory,
                tabView);
            if ([candidate respondsToSelector:NSSelectorFromString(@"updateTabView:")] ||
                [candidate respondsToSelector:NSSelectorFromString(@"layoutTabView:")]) {
                objc_setAssociatedObject(tabView, &PearsTabViewProviderKey,
                    candidate, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                return candidate;
            }
        }
    }
    return nil;
}

static NSSegmentedControl *PearsTabViewSegmentedControl(NSTabView *tabView,
    BOOL create)
{
    NSSegmentedControl *control = objc_getAssociatedObject(tabView,
        &PearsTabViewNativeSegmentedControlKey);
    if (control == nil && create) {
        control = [[NSSegmentedControl alloc] initWithFrame:NSZeroRect];
        control.trackingMode = 0;
        control.target = tabView;
        control.action = @selector(takeSelectedTabViewItemFromSender:);
        objc_setAssociatedObject(tabView, &PearsTabViewNativeSegmentedControlKey,
            control, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [tabView addSubview:control];
    }
    return control;
}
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

static NSSize PearsTabMeasureLabel(NSTabView *tabView, NSTabViewItem *item)
{
    NSFont *font = tabView.font ?: [NSFont systemFontOfSize:
        tabView.controlSize == 1 ? 11.0 : tabView.controlSize == 2 ? 9.0 :
        tabView.controlSize == 3 ? 15.0 : 13.0];
    CTFontRef coreTextFont = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem,
        font.pointSize > 0.0 ? font.pointSize : 13.0, NULL);
    if (coreTextFont == NULL)
        return NSMakeSize((CGFloat)item.label.length * 7.0, 15.0);
    NSDictionary *attributes = @{
        (__bridge NSString *)kCTFontAttributeName: (__bridge id)coreTextFont
    };
    NSAttributedString *attributed = [[NSAttributedString alloc]
        initWithString:item.label ?: @"" attributes:attributes];
    CTLineRef line = CTLineCreateWithAttributedString(
        (__bridge CFAttributedStringRef)attributed);
    CGFloat ascent = 0.0;
    CGFloat descent = 0.0;
    CGFloat leading = 0.0;
    double width = line != NULL
        ? CTLineGetTypographicBounds(line, &ascent, &descent, &leading) : 0.0;
    if (line != NULL)
        CFRelease(line);
    CFRelease(coreTextFont);
    return NSMakeSize((CGFloat)width, ascent + descent + leading);
}

static CGFloat PearsTabViewSegmentHeight(NSTabView *tabView)
{
    // Stable fallback metrics; native providers retain responsibility for their
    // own CoreUI sizing when a supported provider contract is available.
    static const CGFloat heights[] = { 28.0, 24.0, 21.0, 18.0 };
    NSUInteger size = (NSUInteger)MIN(tabView.controlSize, 3);
    return heights[size];
}

static CGFloat PearsTabViewSegmentWidth(NSTabView *tabView,
    NSTabViewItem *item)
{
    NSSize label = PearsTabMeasureLabel(tabView, item);
    CGFloat image = item.image != nil ? MIN(16.0, item.image.size.width) + 6.0 : 0.0;
    return MAX(36.0, ceil(label.width) + image + 24.0);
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

- (void)_setAnimatedSelection:(BOOL)animated
{
    objc_setAssociatedObject(self, &PearsTabViewAnimatedSelectionKey, @(animated),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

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
    objc_setAssociatedObject(self, &PearsTabViewPendingKeyboardItemKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSNumber *keyboardGeneration = objc_getAssociatedObject(self,
        &PearsTabViewKeyboardGenerationKey);
    objc_setAssociatedObject(self, &PearsTabViewKeyboardGenerationKey,
        @(keyboardGeneration.unsignedLongLongValue + 1),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
    if (old.view.superview == self) {
        NSNumber *animate = objc_getAssociatedObject(self,
            &PearsTabViewAnimatedSelectionKey);
        if (animate.boolValue && item.view != nil) {
            NSView *outgoing = old.view;
            unsigned long long generation = PearsTabViewSelectionGeneration(self);
            __weak NSTabView *weakSelf = self;
            __weak NSView *weakOutgoing = outgoing;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 150 * NSEC_PER_MSEC),
                dispatch_get_main_queue(), ^{
                    NSTabView *strongSelf = weakSelf;
                    NSView *view = weakOutgoing;
                    if (strongSelf != nil &&
                        PearsTabViewSelectionGeneration(strongSelf) == generation &&
                        view.superview == strongSelf)
                        [view removeFromSuperview];
                });
        } else {
            [old.view removeFromSuperview];
        }
    }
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
    NSNumber *generation = objc_getAssociatedObject(self,
        &PearsTabViewKeyboardGenerationKey);
    unsigned long long next = generation.unsignedLongLongValue + 1;
    objc_setAssociatedObject(self, &PearsTabViewKeyboardGenerationKey, @(next),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsTabViewPendingKeyboardItemKey, item,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak NSTabView *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 500 * NSEC_PER_MSEC),
        dispatch_get_main_queue(), ^{
            NSTabView *strongSelf = weakSelf;
            if (strongSelf == nil) return;
            NSNumber *current = objc_getAssociatedObject(strongSelf,
                &PearsTabViewKeyboardGenerationKey);
            NSTabViewItem *pending = objc_getAssociatedObject(strongSelf,
                &PearsTabViewPendingKeyboardItemKey);
            if (current.unsignedLongLongValue == next && pending == item &&
                [strongSelf indexOfTabViewItem:item] >= 0 && item.isTabEnabled)
                [strongSelf selectTabViewItem:item];
        });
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
    objc_setAssociatedObject(self, &PearsTabViewPendingKeyboardItemKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSNumber *generation = objc_getAssociatedObject(self,
        &PearsTabViewKeyboardGenerationKey);
    objc_setAssociatedObject(self, &PearsTabViewKeyboardGenerationKey,
        @(generation.unsignedLongLongValue + 1), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSTabViewItem *focusItem = item ?: _focusedTabViewItem;
    if (focusItem != nil && [self indexOfTabViewItem:focusItem] >= 0 &&
        focusItem.isTabEnabled)
        [self selectTabViewItem:focusItem];
}

- (void)layout
{
    [super layout];
    NSArray<NSTabViewItem *> *items = self.tabViewItems;
    BOOL horizontal = self.usesSegmentedControl ||
        (self.tabPosition != 3 && self.tabPosition != 4);
    NSRect bounds = self.bounds;
    if (self.usesSegmentedControl) {
        id provider = PearsTabViewProvider(self);
        SEL update = NSSelectorFromString(@"updateTabView:");
        if (provider != nil) {
            if ([provider respondsToSelector:update])
                ((void (*)(id, SEL, id))objc_msgSend)(provider, update, self);
            else {
                SEL providerLayout = NSSelectorFromString(@"layoutTabView:");
                ((void (*)(id, SEL, id))objc_msgSend)(provider,
                    providerLayout, self);
            }
            _flags.needsLayout = 0;
            return;
        }
        NSSegmentedControl *control = PearsTabViewSegmentedControl(self, YES);
        CGFloat segmentHeight = PearsTabViewSegmentHeight(self);
        control.frame = NSMakeRect(NSMinX(bounds) + 2,
            self.isFlipped ? NSMinY(bounds) + 2 :
                NSMaxY(bounds) - segmentHeight - 2,
            MAX(0, bounds.size.width - 4), segmentHeight);
        NSArray *items = self.tabViewItems;
        control.segmentCount = (long long)items.count;
        CGFloat totalWidth = 0.0;
        for (NSTabViewItem *item in items)
            totalWidth += PearsTabViewSegmentWidth(self, item);
        CGFloat widthScale = totalWidth > control.frame.size.width &&
            totalWidth > 0.0 ? control.frame.size.width / totalWidth : 1.0;
        for (NSUInteger index = 0; index < items.count; index++) {
            NSTabViewItem *item = items[index];
            [control setLabel:item.label ?: @"" forSegment:(long long)index];
            [control setImage:item.image forSegment:(long long)index];
            [control setEnabled:item.isTabEnabled forSegment:(long long)index];
            [control setWidth:PearsTabViewSegmentWidth(self, item) * widthScale
                   forSegment:(long long)index];
        }
        control.segmentStyle = 2;
        control.selectedSegmentBezelColor = self.selectedTabViewItem.color ?:
            [NSColor selectedControlColor];
        control.selectedSegment = [items indexOfObjectIdenticalTo:
            self.selectedTabViewItem] == NSNotFound ? -1 :
            (long long)[items indexOfObjectIdenticalTo:self.selectedTabViewItem];
        _flags.needsLayout = 0;
        NSView *selectedView = self.selectedTabViewItem.view;
        if (selectedView != nil && selectedView.superview == self)
            selectedView.frame = self.contentRect;
        return;
    }
    CGFloat tabHeight = _tabHeight > 0 ? _tabHeight : 24.0;
    if (self.usesSegmentedControl)
        tabHeight = 24.0;
    else if (self.tabViewType != 0)
        tabHeight = 0;
    CGFloat cursor = horizontal ? NSMinX(bounds) + 2 : NSMinY(bounds) + 2;
    CGFloat limit = horizontal ? NSMaxX(bounds) - 2 : NSMaxY(bounds) - 2;
    for (NSTabViewItem *item in items) {
        NSSize labelSize = PearsTabMeasureLabel(self, item);
        CGFloat imageExtent = item.image != nil ? MIN(16.0, item.image.size.width) + 4.0 : 0.0;
        CGFloat extent = MAX(28.0, (horizontal ? labelSize.width :
            labelSize.height) + imageExtent + 16.0);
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
    if (self.usesSegmentedControl) {
        if (PearsTabViewProvider(self) == nil)
            [self layout];
        return;
    }
    if (self.tabViewType != 0 && !self.usesSegmentedControl)
        return;

    // Tab rectangles are laid out in view coordinates. Draw the selected item
    // last so its edge visually joins the content pane.
    [self layout];
    BOOL horizontal = self.usesSegmentedControl ||
        (self.tabPosition != 3 && self.tabPosition != 4);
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
            if (self.usesSegmentedControl)
                fill = item.color ?: (selected ? [NSColor selectedControlColor]
                    : [NSColor controlBackgroundColor]);
            [fill setFill];
            NSBezierPath *shape = [NSBezierPath bezierPath];
            CGFloat radius = self.usesSegmentedControl ? 4.0 :
                MIN(5.0, MIN(rect.size.width, rect.size.height) / 3.0);
            if (horizontal) {
                CGFloat top = self.isFlipped ? NSMinY(rect) : NSMaxY(rect);
                CGFloat bottom = self.isFlipped ? NSMaxY(rect) : NSMinY(rect);
                [shape moveToPoint:NSMakePoint(NSMinX(rect), bottom)];
                [shape lineToPoint:NSMakePoint(NSMinX(rect), top + radius)];
                [shape curveToPoint:NSMakePoint(NSMinX(rect) + radius, top)
                    controlPoint1:NSMakePoint(NSMinX(rect), top)
                    controlPoint2:NSMakePoint(NSMinX(rect), top)];
                [shape lineToPoint:NSMakePoint(NSMaxX(rect) - radius, top)];
                [shape curveToPoint:NSMakePoint(NSMaxX(rect), top + radius)
                    controlPoint1:NSMakePoint(NSMaxX(rect), top)
                    controlPoint2:NSMakePoint(NSMaxX(rect), top)];
                [shape lineToPoint:NSMakePoint(NSMaxX(rect), bottom)];
            } else {
                CGFloat left = self.tabPosition == 3 ? NSMinX(rect) : NSMaxX(rect);
                CGFloat inner = self.tabPosition == 3 ? NSMaxX(rect) : NSMinX(rect);
                [shape moveToPoint:NSMakePoint(inner, NSMinY(rect))];
                [shape lineToPoint:NSMakePoint(left + (left < inner ? radius : -radius),
                    NSMinY(rect))];
                [shape lineToPoint:NSMakePoint(left, NSMinY(rect) + radius)];
                [shape lineToPoint:NSMakePoint(left, NSMaxY(rect) - radius)];
                [shape lineToPoint:NSMakePoint(left + (left < inner ? radius : -radius),
                    NSMaxY(rect))];
                [shape lineToPoint:NSMakePoint(inner, NSMaxY(rect))];
            }
            [shape closePath];
            [shape fill];
            [[NSColor grayColor] setStroke];
            [shape stroke];

            NSSize labelSize = PearsTabMeasureLabel(self, item);
            NSImage *image = item.image;
            CGFloat imageWidth = image != nil ? MIN(16.0, image.size.width) : 0.0;
            CGFloat textLeft = NSMinX(rect) + (horizontal ? 8.0 : 0.0);
            if (image != nil && imageWidth > 0.0) {
                NSRect imageRect = NSMakeRect(textLeft,
                    NSMinY(rect) + (rect.size.height - MIN(16.0, image.size.height)) / 2.0,
                    imageWidth, MIN(16.0, image.size.height));
                [image drawInRect:imageRect fromRect:NSZeroRect
                       operation:NSCompositeSourceOver
                        fraction:item.isTabEnabled ? 1.0 : 0.45];
                textLeft = NSMaxX(imageRect) + 4.0;
            }
            NSColor *textColor = !item.isTabEnabled
                ? [NSColor disabledControlTextColor]
                : (selected ? [NSColor selectedControlTextColor]
                            : [NSColor controlTextColor]);
            [textColor set];
            CGFloat available = horizontal
                ? MAX(0.0, NSMaxX(rect) - textLeft - 6.0)
                : MAX(0.0, rect.size.height - 10.0);
            NSPoint labelOrigin = horizontal
                ? NSMakePoint(textLeft, NSMinY(rect) +
                    (rect.size.height - labelSize.height) / 2.0)
                : NSMakePoint(NSMinX(rect) + (rect.size.width - labelSize.height) / 2.0,
                    NSMinY(rect) + (rect.size.height - labelSize.width) / 2.0);
            if (horizontal && self.allowsTruncatedLabels && labelSize.width > available)
                labelOrigin.x = MAX(textLeft, NSMaxX(rect) - labelSize.width - 6.0);
            CTFontRef labelFont = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem,
                self.font.pointSize > 0 ? self.font.pointSize : 13.0, NULL);
            NSDictionary *labelAttributes = labelFont != NULL
                ? @{ (__bridge NSString *)kCTFontAttributeName: (__bridge id)labelFont }
                : @{};
            NSAttributedString *attributed = [[NSAttributedString alloc]
                initWithString:item.label ?: @"" attributes:labelAttributes];
            CTLineRef labelLine = CTLineCreateWithAttributedString(
                (__bridge CFAttributedStringRef)attributed);
            if (!horizontal && labelLine != NULL) {
                CGContextRef context = NSGraphicsContext.currentContext.CGContext;
                if (context != NULL) {
                    CGContextSaveGState(context);
                    CGContextTranslateCTM(context,
                        self.tabPosition == 3 ? NSMinX(rect) + rect.size.width / 2.0 :
                            NSMinX(rect) + rect.size.width / 2.0,
                        NSMinY(rect) + rect.size.height / 2.0);
                    CGContextRotateCTM(context, self.tabPosition == 3 ? M_PI_2 : -M_PI_2);
                    CGContextSetTextPosition(context, -labelSize.width / 2.0,
                        -labelSize.height / 2.0);
                    CTLineDraw(labelLine, context);
                    CGContextRestoreGState(context);
                }
            } else if (horizontal) {
                [item.label drawAtPoint:labelOrigin withAttributes:@{
                    @"NSFont": self.font ?: [NSFont systemFontOfSize:13.0]
                }];
            }
            if (labelLine != NULL)
                CFRelease(labelLine);
            if (labelFont != NULL)
                CFRelease(labelFont);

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
    if (!enabled) {
        NSSegmentedControl *control = PearsTabViewSegmentedControl(self, NO);
        [control removeFromSuperview];
    }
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
    if (self.usesSegmentedControl) {
        CGFloat stripHeight = PearsTabViewSegmentHeight(self) + 2.0;
        rect.origin.x += 1;
        rect.origin.y += stripHeight;
        rect.size.width = MAX(0, rect.size.width - 2);
        rect.size.height = MAX(0, rect.size.height - stripHeight - 1.0);
        return rect;
    }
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
        if (_typeFlags.tabPosition == 3)
            rect.origin.x += tabHeight + 1;
        rect.size.width = MAX(0, rect.size.width - tabHeight - 2);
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
            (void)characters;
            double labelWidth = PearsTabMeasureLabel(self, item).width;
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

@end
