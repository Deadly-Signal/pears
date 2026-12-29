// SPDX-License-Identifier: MIT
#import <AppKit/NSTabView.h>
#import <Foundation/NSMutableArray.h>
#import <objc/runtime.h>

static char PearsTabViewItemsKey;
static char PearsTabViewDelegateKey;
static char PearsTabViewSelectedKey;
static char PearsTabViewItemOwnerKey;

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
    NSMutableArray *replacement = [[NSMutableArray alloc] init];
    for (id item in items ?: @[])
        if ([item isKindOfClass:[NSTabViewItem class]] &&
            ![replacement containsObject:item])
            [replacement addObject:item];

    NSTabViewItem *oldSelection = _selectedTabViewItem;
    for (NSTabViewItem *item in self.tabViewItems) {
        if (![replacement containsObject:item]) {
            if (item.view.superview == self)
                [item.view removeFromSuperview];
            objc_setAssociatedObject(item, &PearsTabViewItemOwnerKey, nil,
                                     OBJC_ASSOCIATION_ASSIGN);
        }
    }
    for (NSTabViewItem *item in replacement)
        objc_setAssociatedObject(item, &PearsTabViewItemOwnerKey, self,
                                 OBJC_ASSOCIATION_ASSIGN);

    NSArray *copied = [replacement copy];
    _tabViewItems = copied;
    objc_setAssociatedObject(self, &PearsTabViewItemsKey, copied,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (oldSelection != nil && ![copied containsObject:oldSelection])
        [self selectTabViewItemAtIndex:copied.count == 0 ? -1 :
            MIN((long long)copied.count - 1, [self indexOfTabViewItem:oldSelection])];
    if (oldSelection == nil && copied.count != 0)
        [self selectTabViewItemAtIndex:0];
    [self setNeedsDisplay:YES];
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
    if (item == nil || [self indexOfTabViewItem:item] >= 0 ||
        (objc_getAssociatedObject(item, &PearsTabViewItemOwnerKey) != nil &&
         objc_getAssociatedObject(item, &PearsTabViewItemOwnerKey) != self)) return;
    NSMutableArray *items = [self.tabViewItems mutableCopy];
    index = MAX(0, MIN(index, (long long)items.count));
    [items insertObject:item atIndex:(NSUInteger)index];
    [self setTabViewItems:items];
}
- (void)removeTabViewItem:(NSTabViewItem *)item
{
    long long index = [self indexOfTabViewItem:item];
    if (index < 0) return;
    NSMutableArray *items = [self.tabViewItems mutableCopy];
    [items removeObjectAtIndex:(NSUInteger)index];
    [self setTabViewItems:items];
}

- (void)selectTabViewItem:(NSTabViewItem *)item
{
    if (item != nil && [self indexOfTabViewItem:item] < 0) return;
    if (item != nil && !item.isTabEnabled) return;
    NSTabViewItem *old = _selectedTabViewItem;
    if (old == item) return;
    id<NSTabViewDelegate> delegate = self.delegate;
    if (item != nil && [delegate respondsToSelector:
        @selector(tabView:shouldSelectTabViewItem:)] &&
        ![delegate tabView:self shouldSelectTabViewItem:item]) return;
    if ([delegate respondsToSelector:@selector(tabView:willSelectTabViewItem:)])
        [delegate tabView:self willSelectTabViewItem:item];

    if (old.view.superview == self) [old.view removeFromSuperview];
    _selectedTabViewItem = item;
    objc_setAssociatedObject(self, &PearsTabViewSelectedKey, item,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (item.view != nil) [self addSubview:item.view];
    [self setNeedsDisplay:YES];
    delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(tabView:didSelectTabViewItem:)])
        [delegate tabView:self didSelectTabViewItem:item];
}
- (void)selectTabViewItemAtIndex:(long long)index
{
    if (index == -1) { [self selectTabViewItem:nil]; return; }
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

- (id)delegate { return objc_getAssociatedObject(self, &PearsTabViewDelegateKey); }
- (void)setDelegate:(id)value
{
    objc_setAssociatedObject(self, &PearsTabViewDelegateKey, value,
                             OBJC_ASSOCIATION_ASSIGN);
}
- (unsigned long long)tabViewType { return _typeFlags.tabViewBorderType; }
- (void)setTabViewType:(unsigned long long)value { self.tabViewBorderType = value; }
- (unsigned long long)tabPosition { return _typeFlags.tabPosition; }
- (void)setTabPosition:(unsigned long long)value { _typeFlags.tabPosition = value & 0x1f; [self setNeedsDisplay:YES]; }
- (unsigned long long)tabViewBorderType { return _typeFlags.tabViewBorderType; }
- (void)setTabViewBorderType:(unsigned long long)value { _typeFlags.tabViewBorderType = value & 0x7; [self setNeedsDisplay:YES]; }
- (signed char)allowsTruncatedLabels { return _allowTruncatedLabels; }
- (void)setAllowsTruncatedLabels:(signed char)value { _allowTruncatedLabels = value != 0; }
- (signed char)drawsBackground { return _drawsBackground; }
- (void)setDrawsBackground:(signed char)value { _drawsBackground = value != 0; [self setNeedsDisplay:YES]; }
- (NSRect)contentRect { return self.bounds; }
- (NSSize)minimumSize { return NSMakeSize(0, 0); }

// TODO: Implement Tahoe tab chrome, hit-testing, and segmented-control presentation.
// TODO: Implement selection transition animation, keyboard focus, and full delegate callbacks.
@end
