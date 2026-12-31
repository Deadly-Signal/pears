// SPDX-License-Identifier: MIT
#import <AppKit/NSTabViewController.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <AppKit/NSTabView.h>
#import <AppKit/NSToolbar.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#import <math.h>

static char NSTabViewControllerForItemKey;
static char NSTabViewControllerToolbarItemsKey;
static NSString * const NSTabStyleKey = @"tabStyle";
static NSString * const NSTabTransitionOptionsKey = @"transitionOptions";
static NSString * const NSTabPropagatesTitleKey = @"propagatesTitle";
static NSString * const NSTabToolbarItemPrefix = @"NSTabViewControllerTab.";
static NSString * const NSTabTransitionGenerationKey = @"transitionGeneration";
static NSString * const NSTabTransitionDurationKey = @"transitionDuration";

static NSTimeInterval NSTabTransitionDuration(NSDictionary *state)
{
    id value = state[NSTabTransitionDurationKey];
    double duration = [value respondsToSelector:@selector(doubleValue)]
        ? [value doubleValue] : 0.15;
    return isfinite(duration) && duration > 0.0 ? fmin(duration, 10.0) : 0.15;
}

@interface NSTabView (NSTabViewControllerTransition)
- (void)_setAnimatedSelection:(BOOL)animated;
@end

static NSString *NSTabToolbarIdentifierForItem(NSTabViewItem *item)
{
    id identifier = item.identifier;
    if ([identifier isKindOfClass:[NSString class]])
        return [NSTabToolbarItemPrefix stringByAppendingString:identifier];
    return [NSString stringWithFormat:@"%@%p", NSTabToolbarItemPrefix, item];
}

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

static NSString *NSTabTitleForItem(NSTabViewItem *item)
{
    NSViewController *controller = NSTabControllerForItem(item);
    if (controller != nil && controller.title.length != 0)
        return controller.title;
    return item.label;
}

@implementation NSTabViewController

+ (unsigned long long)defaultTransitionOptions
{
    return 0;
}

- (instancetype)initWithNibName:(NSString *)name bundle:(NSBundle *)bundle
{
    self = [super initWithNibName:name bundle:bundle];
    if (self != nil) {
        _tabViewControllerPrivateData = [[NSMutableDictionary alloc] init];
        _tabViewControllerFlags._changingSelection = 0;
        ((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabTransitionOptionsKey] = @0;
        ((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabPropagatesTitleKey] = @NO;
        self.selectedTabViewItemIndex = -1;
    }
    return self;
}

- (void)loadView
{
    if (self.viewIfLoaded != nil)
        return;
    NSRect frame = NSZeroRect;
    if (_tabView != nil)
        frame = _tabView.frame;
    else
        _tabView = [[NSTabView alloc] initWithFrame:frame];
    self.view = _tabView;
    _tabView.delegate = self;
    _tabView.tabViewItems = self.tabViewItems;
    long long index = self.selectedTabViewItemIndex;
    NSArray *items = self.tabViewItems;
    if (index >= 0 && (unsigned long long)index < items.count)
        [_tabView selectTabViewItemAtIndex:index];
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
    if (_tabView != nil && view != nil && view != _tabView) {
        [view addSubview:_tabView];
        _tabView.frame = view.bounds;
        _tabView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    } else if (selectedView != nil && view != nil)
        [view addSubview:selectedView];
}

- (NSTabView *)tabView { return _tabView; }
- (void)setTabView:(NSTabView *)tabView
{
    if (_tabView == tabView)
        return;
    if (_tabView != nil) {
        _tabView.delegate = nil;
        _tabView.tabViewItems = @[];
    }
    _tabView = tabView;
    if (tabView == nil)
        return;
    tabView.delegate = self;
    tabView.tabViewItems = self.tabViewItems;
    long long index = self.selectedTabViewItemIndex;
    [tabView selectTabViewItemAtIndex:index];
    NSView *rootView = self.viewIfLoaded;
    if (rootView != nil && rootView != tabView) {
        [rootView addSubview:tabView];
        tabView.frame = rootView.bounds;
        tabView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    }
}

- (long long)tabStyle
{
    return [((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabStyleKey]
        longLongValue];
}
- (void)setTabStyle:(long long)value
{
    if (value < 0 || value > 7)
        return;
    long long oldValue = self.tabStyle;
    if (oldValue == value)
        return;
    ((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabStyleKey] = @(value);
    if (_tabView != nil)
        _tabView.tabViewType = value == 0 ? 0 : (unsigned long long)value;
    if (_tabView != nil) {
        [_tabView setNeedsDisplay:YES];
        [_tabView setNeedsLayout:YES];
    }
    NSView *rootView = self.viewIfLoaded;
    if (rootView != nil) {
        [rootView setNeedsDisplay:YES];
        [rootView setNeedsLayout:YES];
    }
}
- (unsigned long long)transitionOptions
{
    id value = ((NSMutableDictionary *)_tabViewControllerPrivateData)
        [NSTabTransitionOptionsKey];
    return value == nil ? self.class.defaultTransitionOptions :
        [value unsignedLongLongValue];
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

- (NSString *)title
{
    if (self.canPropagateSelectedChildViewControllerTitle) {
        NSViewController *selected = [self selectedChildViewController];
        if (selected != nil)
            return selected.title;
    }
    return [super title];
}

- (NSViewController *)selectedChildViewController
{
    long long index = self.selectedTabViewItemIndex;
    NSArray<NSTabViewItem *> *items = self.tabViewItems;
    if (index < 0 || (unsigned long long)index >= items.count)
        return nil;
    NSTabViewItem *item = items[(NSUInteger)index];
    NSViewController *controller = NSTabControllerForItem(item);
    if (controller != nil)
        return controller;
    id identifier = item.identifier;
    return [identifier isKindOfClass:[NSViewController class]] ? identifier : nil;
}
- (void)setCanPropagateSelectedChildViewControllerTitle:(signed char)value
{
    ((NSMutableDictionary *)_tabViewControllerPrivateData)[NSTabPropagatesTitleKey] =
        @(value != 0);
    [self _updateSelectedTabTitle];
}

- (void)_updateSelectedTabTitle
{
    NSTabViewItem *item = self.selectedTabViewItemIndex >= 0 &&
        (unsigned long long)self.selectedTabViewItemIndex < self.tabViewItems.count
        ? self.tabViewItems[(NSUInteger)self.selectedTabViewItemIndex] : nil;
    if (item != nil && self.canPropagateSelectedChildViewControllerTitle)
        item.label = NSTabTitleForItem(item) ?: @"";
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
    NSArray<NSTabViewItem *> *previousItems = self.tabViewItems;
    long long previousIndex = self.selectedTabViewItemIndex;
    NSTabViewItem *previousSelection = nil;
    if (previousIndex >= 0 &&
        (unsigned long long)previousIndex < previousItems.count)
        previousSelection = previousItems[(NSUInteger)previousIndex];
    NSMutableArray *replacement = [[NSMutableArray alloc] init];
    for (id item in items) {
        if (![item isKindOfClass:[NSTabViewItem class]] ||
            [replacement containsObject:item])
            continue;
        [replacement addObject:item];
    }
    NSView *rootView = self.viewIfLoaded;
    for (NSTabViewItem *oldItem in previousItems) {
        NSView *itemView = oldItem.view;
        if (itemView.superview == rootView)
            [itemView removeFromSuperview];
        if ([replacement indexOfObjectIdenticalTo:oldItem] == NSNotFound) {
            NSViewController *oldController = NSTabControllerForItem(oldItem);
            if (oldController.parentViewController == self)
                [oldController removeFromParentViewController];
            NSTabSetControllerForItem(oldItem, nil);
        }
    }
    ((NSMutableDictionary *)_tabViewControllerPrivateData)[@"tabViewItems"] =
        replacement;
    if (_tabView != nil) {
        _tabViewControllerFlags._changingSelection = 1;
        _tabView.tabViewItems = replacement;
        _tabViewControllerFlags._changingSelection = 0;
    }
    long long selected = -1;
    if (previousSelection != nil) {
        NSUInteger preservedIndex =
            [replacement indexOfObjectIdenticalTo:previousSelection];
        if (preservedIndex != NSNotFound)
            selected = (long long)preservedIndex;
    } else if (replacement.count != 0) {
        selected = 0;
    }
    if (selected < 0 && replacement.count != 0)
        selected = MIN(previousIndex, (long long)replacement.count - 1);
    ((NSMutableDictionary *)_tabViewControllerPrivateData)
        [@"selectedTabViewItemIndex"] = @(previousIndex);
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
    NSView *newView = index >= 0 ? [items[(NSUInteger)index] view] : nil;
    NSView *container = _tabView ?: rootView;
    if (oldIndex >= 0 && (unsigned long long)oldIndex < items.count) {
        NSView *oldView = [items[(NSUInteger)oldIndex] view];
        if (oldView != newView && oldView.superview == container) {
            if (newView != nil && self.transitionOptions != 0) {
                [container addSubview:newView];
                newView.frame = _tabView != nil ? _tabView.contentRect : container.bounds;
                [_tabView _setAnimatedSelection:YES];
                NSMutableDictionary *state = (NSMutableDictionary *)_tabViewControllerPrivateData;
                unsigned long long generation =
                    [state[NSTabTransitionGenerationKey] unsignedLongLongValue] + 1;
                state[NSTabTransitionGenerationKey] = @(generation);
                __weak NSTabViewController *weakSelf = self;
                __weak NSView *weakOldView = oldView;
                __weak NSView *weakNewView = newView;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                    (int64_t)(NSTabTransitionDuration(
                        (NSMutableDictionary *)_tabViewControllerPrivateData) *
                        NSEC_PER_SEC)),
                    dispatch_get_main_queue(), ^{
                        NSTabViewController *strongSelf = weakSelf;
                        NSView *outgoing = weakOldView;
                        NSView *incoming = weakNewView;
                        if (strongSelf == nil || outgoing == nil || incoming == nil)
                            return;
                        NSMutableDictionary *state =
                            (NSMutableDictionary *)strongSelf->_tabViewControllerPrivateData;
                        if ([state[NSTabTransitionGenerationKey] unsignedLongLongValue] != generation)
                            return;
                        [outgoing removeFromSuperview];
                        [incoming setNeedsDisplay:YES];
                    });
            } else {
                [oldView removeFromSuperview];
            }
        }
    }
    ((NSMutableDictionary *)_tabViewControllerPrivateData)
        [@"selectedTabViewItemIndex"] = @(index);
    if (_tabView != nil && _tabView.selectedTabViewItem !=
        (index >= 0 ? items[(NSUInteger)index] : nil)) {
        if (self.transitionOptions != 0 && oldIndex >= 0)
            [_tabView _setAnimatedSelection:YES];
        [_tabView selectTabViewItemAtIndex:index];
        [_tabView _setAnimatedSelection:NO];
    }
    if (index >= 0 && _tabView == nil && rootView != nil) {
        if (newView.superview != rootView)
            [rootView addSubview:newView];
        newView.frame = rootView.bounds;
    }
    _tabViewControllerFlags._changingSelection = 0;
    [self _updateSelectedTabTitle];
}

- (BOOL)tabView:(NSTabView *)tabView shouldSelectTabViewItem:(NSTabViewItem *)item
{
    // Tahoe's controller always accepts selection and does not proxy delegate
    // callbacks: the controller itself is the NSTabView delegate.
    (void)tabView;
    (void)item;
    return YES;
}

- (void)tabView:(NSTabView *)tabView willSelectTabViewItem:(NSTabViewItem *)item
{
    (void)tabView;
    (void)item;
}

- (void)tabView:(NSTabView *)tabView didSelectTabViewItem:(NSTabViewItem *)item
{
    if (tabView != _tabView || _tabViewControllerFlags._changingSelection)
        return;
    NSUInteger index = [self.tabViewItems indexOfObjectIdenticalTo:item];
    if (index == NSNotFound)
        return;
    [self setSelectedTabViewItemIndex:(long long)index];
}

- (void)tabViewDidChangeNumberOfTabViewItems:(NSTabView *)tabView
{
    // Tahoe leaves the notification callback empty; item mutations are
    // performed through the controller's tabViewItems API.
    (void)tabView;
}

- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar
{
    (void)toolbar;
    NSMutableArray *identifiers = [[NSMutableArray alloc] init];
    for (NSTabViewItem *item in self.tabViewItems)
        [identifiers addObject:NSTabToolbarIdentifierForItem(item)];
    return identifiers;
}

- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar
{
    return [self toolbarAllowedItemIdentifiers:toolbar];
}

- (NSArray *)toolbarSelectableItemIdentifiers:(NSToolbar *)toolbar
{
    return [self toolbarAllowedItemIdentifiers:toolbar];
}

- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar
    itemForItemIdentifier:(NSString *)identifier
    willBeInsertedIntoToolbar:(BOOL)willBeInserted
{
    (void)toolbar;
    (void)willBeInserted;
    for (NSTabViewItem *tabItem in self.tabViewItems) {
        if (![NSTabToolbarIdentifierForItem(tabItem) isEqualToString:identifier])
            continue;
        NSMutableDictionary *items = objc_getAssociatedObject(self,
            &NSTabViewControllerToolbarItemsKey);
        if (items == nil) {
            items = [[NSMutableDictionary alloc] init];
            objc_setAssociatedObject(self, &NSTabViewControllerToolbarItemsKey,
                items, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        NSToolbarItem *toolbarItem = items[identifier];
        if (toolbarItem == nil) {
            toolbarItem = [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
            items[identifier] = toolbarItem;
        }
        id tabIdentifier = tabItem.identifier;
        NSString *fallbackLabel = [tabIdentifier isKindOfClass:[NSString class]]
            ? tabIdentifier : NSTabToolbarIdentifierForItem(tabItem);
        toolbarItem.label = NSTabTitleForItem(tabItem) ?: fallbackLabel;
        toolbarItem.image = tabItem.image;
        toolbarItem.toolTip = tabItem.toolTip;
        toolbarItem.paletteLabel = toolbarItem.label;
        toolbarItem.target = self;
        toolbarItem.action = @selector(_selectTabFromToolbarItem:);
        return toolbarItem;
    }
    return nil;
}

- (void)_selectTabFromToolbarItem:(NSToolbarItem *)toolbarItem
{
    NSString *identifier = toolbarItem.itemIdentifier;
    for (NSUInteger index = 0; index < self.tabViewItems.count; index++) {
        if ([NSTabToolbarIdentifierForItem(self.tabViewItems[index])
            isEqualToString:identifier]) {
            self.selectedTabViewItemIndex = (long long)index;
            return;
        }
    }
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
    item.label = controller.title ?: @"";
    item.view = controller.view;
    NSTabSetControllerForItem(item, controller);
    [self addChildViewController:controller];
    [self insertTabViewItem:item atIndex:index];
}

- (void)removeChildViewControllerAtIndex:(long long)index
{
    NSArray *items = self.tabViewItems;
    if (index >= 0 && (unsigned long long)index < items.count) {
        NSViewController *controller = NSTabControllerForItem(items[(NSUInteger)index]);
        [self removeTabViewItem:items[(NSUInteger)index]];
        [controller removeFromParentViewController];
    }
}

- (void)setChildViewControllers:(NSArray<NSViewController *> *)controllers
{
    NSArray<NSViewController *> *previousChildren = self.childViewControllers;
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
        item.label = controller.title ?: @"";
        item.view = controller.view;
        NSTabSetControllerForItem(item, controller);
        [self addChildViewController:controller];
        [items addObject:item];
    }
    for (NSViewController *oldChild in previousChildren)
        if ([items indexOfObjectPassingTest:^BOOL(NSTabViewItem *item,
            NSUInteger idx, BOOL *stop) {
                (void)idx;
                (void)stop;
                return NSTabControllerForItem(item) == oldChild;
            }] == NSNotFound)
            [oldChild removeFromParentViewController];
    [self setTabViewItems:items];
    self.selectedTabViewItemIndex = items.count == 0 ? -1 : 0;
}

// NSTabView owns runtime probing for Tahoe tab chrome providers; when none of
// the supported private factory contracts exist it supplies a native
// NSSegmentedControl fallback. Controller toolbar items remain deterministic.
@end
