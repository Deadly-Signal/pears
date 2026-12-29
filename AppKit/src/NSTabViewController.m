// SPDX-License-Identifier: MIT
#import <AppKit/NSTabViewController.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char NSTabViewControllerForItemKey;
static NSString * const NSTabStyleKey = @"tabStyle";
static NSString * const NSTabTransitionOptionsKey = @"transitionOptions";
static NSString * const NSTabPropagatesTitleKey = @"propagatesTitle";

static NSViewController *NSTabControllerForItem(NSTabViewItem *item)
{
    return objc_getAssociatedObject(item, &NSTabViewControllerForItemKey);
}

static void NSTabSetControllerForItem(NSTabViewItem *item,
    NSViewController *controller)
{
    objc_setAssociatedObject(item, &NSTabViewControllerForItemKey, controller,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSTabViewController

- (instancetype)initWithNibName:(NSString *)name bundle:(NSBundle *)bundle
{
    self = [super initWithNibName:name bundle:bundle];
    if (self != nil) {
        _tabViewControllerPrivateData = [[NSMutableDictionary alloc] init];
        _tabViewControllerFlags._changingSelection = 0;
        self.selectedTabViewItemIndex = -1;
    }
    return self;
}

- (void)loadView
{
    if (self.viewIfLoaded != nil)
        return;
    self.view = [[NSView alloc] initWithFrame:NSZeroRect];
    long long index = self.selectedTabViewItemIndex;
    NSArray *items = self.tabViewItems;
    if (index >= 0 && (unsigned long long)index < items.count)
        [self.view addSubview:[items[(NSUInteger)index] view]];
}

- (void)setView:(NSView *)view
{
    NSView *oldView = self.viewIfLoaded;
    NSView *selectedView = nil;
    NSArray *items = self.tabViewItems;
    long long index = self.selectedTabViewItemIndex;
    if (index >= 0 && (unsigned long long)index < items.count)
        selectedView = [items[(NSUInteger)index] view];
    if (selectedView.superview == oldView)
        [selectedView removeFromSuperview];
    [super setView:view];
    if (selectedView != nil && view != nil)
        [view addSubview:selectedView];
}

- (NSTabView *)tabView { return _tabView; }
- (void)setTabView:(NSTabView *)tabView { _tabView = tabView; }

- (long long)tabStyle
{
    return [((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabStyleKey]
        longLongValue];
}
- (void)setTabStyle:(long long)value
{
    ((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabStyleKey] = @(value);
}
- (unsigned long long)transitionOptions
{
    return [((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabTransitionOptionsKey]
        unsignedLongLongValue];
}
- (void)setTransitionOptions:(unsigned long long)value
{
    ((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabTransitionOptionsKey] = @(value);
}
- (signed char)canPropagateSelectedChildViewControllerTitle
{
    return [((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabPropagatesTitleKey]
        boolValue];
}
- (void)setCanPropagateSelectedChildViewControllerTitle:(signed char)value
{
    ((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabPropagatesTitleKey] =
        @(value != 0);
}

- (NSArray<NSTabViewItem *> *)tabViewItems
{
    return [((NSMutableDictionary *)_tabViewControllerPrivateData)[@"tabViewItems"]
        copy] ?: @[];
}

- (void)setTabViewItems:(NSArray<NSTabViewItem *> *)items
{
    if (_tabViewControllerFlags._changingSelection)
        return;
    NSMutableArray *replacement = [[NSMutableArray alloc] init];
    for (id item in items) {
        if (![item isKindOfClass:[NSTabViewItem class]] ||
            [replacement containsObject:item])
            continue;
        [replacement addObject:item];
    }
    NSView *rootView = self.viewIfLoaded;
    for (NSTabViewItem *oldItem in [self tabViewItems]) {
        NSView *itemView = oldItem.view;
        if (itemView.superview == rootView)
            [itemView removeFromSuperview];
    }
    ((NSMutableDictionary *)_tabViewControllerPrivateData)[@"tabViewItems"] =
        replacement;
    long long selected = self.selectedTabViewItemIndex;
    if (selected >= (long long)replacement.count)
        selected = replacement.count == 0 ? -1 : (long long)replacement.count - 1;
    else if (selected < 0 && replacement.count != 0)
        selected = 0;
    ((NSMutableDictionary *)_tabViewControllerPrivateData)
        [@"selectedTabViewItemIndex"] = @(-1);
    [self setSelectedTabViewItemIndex:selected];
}

- (long long)selectedTabViewItemIndex
{
    id value = ((NSMutableDictionary *)_tabViewControllerPrivateData)
        [@"selectedTabViewItemIndex"];
    return value == nil ? -1 : [value longLongValue];
}

- (void)setSelectedTabViewItemIndex:(long long)index
{
    NSArray *items = self.tabViewItems;
    if (index < -1 || (index >= 0 && (unsigned long long)index >= items.count))
        return;
    long long oldIndex = self.selectedTabViewItemIndex;
    if (oldIndex == index)
        return;
    _tabViewControllerFlags._changingSelection = 1;
    NSView *rootView = self.viewIfLoaded;
    if (oldIndex >= 0 && (unsigned long long)oldIndex < items.count) {
        NSView *oldView = [items[(NSUInteger)oldIndex] view];
        if (oldView.superview == rootView)
            [oldView removeFromSuperview];
    }
    ((NSMutableDictionary *)_tabViewControllerPrivateData)
        [@"selectedTabViewItemIndex"] = @(index);
    if (index >= 0 && rootView != nil)
        [rootView addSubview:[items[(NSUInteger)index] view]];
    _tabViewControllerFlags._changingSelection = 0;
}

- (void)addTabViewItem:(NSTabViewItem *)item
{
    [self insertTabViewItem:item atIndex:(long long)self.tabViewItems.count];
}

- (void)insertTabViewItem:(NSTabViewItem *)item atIndex:(long long)index
{
    if (item == nil || ![item isKindOfClass:[NSTabViewItem class]] ||
        [self.tabViewItems containsObject:item])
        return;
    NSMutableArray *items = [[self tabViewItems] mutableCopy];
    if (index < 0)
        index = 0;
    if ((unsigned long long)index > items.count)
        index = (long long)items.count;
    [items insertObject:item atIndex:(NSUInteger)index];
    [self setTabViewItems:items];
    if (self.selectedTabViewItemIndex == -1)
        self.selectedTabViewItemIndex = index;
    else if (self.selectedTabViewItemIndex >= index)
        self.selectedTabViewItemIndex++;
}

- (void)moveTabViewItem:(NSTabViewItem *)item toIndex:(long long)index
{
    NSMutableArray *items = [[self tabViewItems] mutableCopy];
    NSUInteger oldIndex = [items indexOfObjectIdenticalTo:item];
    if (oldIndex == NSNotFound || index < 0)
        return;
    if ((unsigned long long)index >= items.count)
        index = (long long)items.count - 1;
    [items removeObjectAtIndex:oldIndex];
    [items insertObject:item atIndex:(NSUInteger)index];
    long long selected = self.selectedTabViewItemIndex;
    if (selected == (long long)oldIndex)
        selected = index;
    else if (oldIndex < (NSUInteger)selected && index >= selected)
        selected--;
    else if (oldIndex > (NSUInteger)selected && index <= selected)
        selected++;
    [self setTabViewItems:items];
    self.selectedTabViewItemIndex = selected;
}

- (void)removeTabViewItem:(NSTabViewItem *)item
{
    NSMutableArray *items = [[self tabViewItems] mutableCopy];
    NSUInteger index = [items indexOfObjectIdenticalTo:item];
    if (index == NSNotFound)
        return;
    long long selected = self.selectedTabViewItemIndex;
    [items removeObjectAtIndex:index];
    [self setTabViewItems:items];
    if (items.count == 0)
        selected = -1;
    else if (selected == (long long)index)
        selected = MIN((long long)index, (long long)items.count - 1);
    else if (selected > (long long)index)
        selected--;
    self.selectedTabViewItemIndex = selected;
}

- (NSTabViewItem *)tabViewItemForViewController:
    (NSViewController *)controller
{
    if (controller == nil)
        return nil;
    for (NSTabViewItem *item in self.tabViewItems)
        if (NSTabControllerForItem(item) == controller ||
            item.identifier == controller)
            return item;
    return nil;
}

- (void)insertChildViewController:(NSViewController *)controller
                          atIndex:(long long)index
{
    if (controller == nil || [self tabViewItemForViewController:controller])
        return;
    NSTabViewItem *item = [[NSTabViewItem alloc]
        initWithIdentifier:controller];
    item.view = controller.view;
    NSTabSetControllerForItem(item, controller);
    [self insertTabViewItem:item atIndex:index];
}

- (void)removeChildViewControllerAtIndex:(long long)index
{
    NSArray *items = self.tabViewItems;
    if (index >= 0 && (unsigned long long)index < items.count)
        [self removeTabViewItem:items[(NSUInteger)index]];
}

- (void)setChildViewControllers:(NSArray<NSViewController *> *)controllers
{
    NSMutableArray *items = [[NSMutableArray alloc] init];
    for (NSViewController *controller in controllers) {
        BOOL alreadyPresent = NO;
        for (NSTabViewItem *item in items)
            if (NSTabControllerForItem(item) == controller) {
                alreadyPresent = YES;
                break;
            }
        if (controller == nil || alreadyPresent)
            continue;
        NSTabViewItem *item = [[NSTabViewItem alloc]
            initWithIdentifier:controller];
        item.view = controller.view;
        NSTabSetControllerForItem(item, controller);
        [items addObject:item];
    }
    [self setTabViewItems:items];
    self.selectedTabViewItemIndex = items.count == 0 ? -1 : 0;
}

// TODO: Integrate a real NSTabView, tab-bar UI, transition animation, and title propagation.
@end
