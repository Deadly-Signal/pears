// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSSplitView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSGeometry.h>
#include <math.h>

@implementation NSSplitViewController

- (instancetype)initWithNibName:(NSString *)name bundle:(NSBundle *)bundle
{
    self = [super initWithNibName:name bundle:bundle];
    if (self != nil) {
        _splitViewItems = [[NSMutableArray alloc] init];
        _minimumThicknessForInlineSidebars = 0.0;
    }
    return self;
}

- (void)loadView
{
    if (self.viewIfLoaded != nil)
        return;
    NSSplitView *view = [[NSSplitView alloc] initWithFrame:NSZeroRect];
    _splitView = view;
    for (NSSplitViewItem *item in _splitViewItems)
        if (item.viewController != nil)
            [view addArrangedSubview:item.viewController.view];
    self.view = view;
}

- (void)setView:(NSView *)newView
{
    [super setView:newView];
}

- (NSSplitView *)splitView { return _splitView; }
- (void)setSplitView:(NSSplitView *)splitView
{
    if (_splitView == splitView)
        return;
    _splitView = splitView;
    for (NSSplitViewItem *item in _splitViewItems)
        if (item.viewController != nil)
            [_splitView addArrangedSubview:item.viewController.view];
}

- (NSArray *)splitViewItems
{
    return [_splitViewItems copy] ?: @[];
}

- (void)setSplitViewItems:(NSArray *)items
{
    if (_flags.settingSplitViewItems)
        return;
    _flags.settingSplitViewItems = 1;
    NSMutableArray *replacement = [[NSMutableArray alloc] init];
    for (id candidate in items) {
        if (![candidate isKindOfClass:[NSSplitViewItem class]] ||
            [replacement containsObject:candidate])
            continue;
        [replacement addObject:candidate];
    }
    _splitViewItems = replacement;
    if (_splitView != nil) {
        for (NSView *subview in _splitView.arrangedSubviews) {
            [_splitView removeArrangedSubview:subview];
            [subview removeFromSuperview];
        }
        for (NSSplitViewItem *item in replacement)
            if (item.viewController != nil)
                [_splitView addArrangedSubview:item.viewController.view];
    }
    _flags.settingSplitViewItems = 0;
}

- (NSSplitViewItem *)splitViewItemForViewController:
    (NSViewController *)controller
{
    if (controller == nil)
        return nil;
    for (NSSplitViewItem *item in _splitViewItems)
        if (item.viewController == controller)
            return item;
    return nil;
}

- (void)addSplitViewItem:(NSSplitViewItem *)item
{
    [self insertSplitViewItem:item atIndex:(long long)_splitViewItems.count];
}

- (void)insertSplitViewItem:(NSSplitViewItem *)item atIndex:(long long)index
{
    if (item == nil || ![item isKindOfClass:[NSSplitViewItem class]] ||
        [_splitViewItems containsObject:item])
        return;
    if (index < 0)
        index = 0;
    if ((unsigned long long)index > _splitViewItems.count)
        index = (long long)_splitViewItems.count;
    [_splitViewItems insertObject:item atIndex:(NSUInteger)index];
    if (_splitView != nil && item.viewController != nil)
        [_splitView insertArrangedSubview:item.viewController.view atIndex:index];
}

- (void)removeSplitViewItem:(NSSplitViewItem *)item
{
    NSUInteger index = [_splitViewItems indexOfObjectIdenticalTo:item];
    if (index != NSNotFound)
        [_splitViewItems removeObjectAtIndex:index];
    if (_splitView != nil && item.viewController != nil) {
        NSView *view = item.viewController.view;
        [_splitView removeArrangedSubview:view];
        [view removeFromSuperview];
    }
}

- (double)minimumThicknessForInlineSidebars
{
    return _minimumThicknessForInlineSidebars;
}

- (void)setMinimumThicknessForInlineSidebars:(double)value
{
    if (isfinite(value) && value >= 0.0)
        _minimumThicknessForInlineSidebars = value;
}

- (double)minimumSizeForInlineSidebars
{
    return _minimumThicknessForInlineSidebars;
}

- (void)setMinimumSizeForInlineSidebars:(double)value
{
    self.minimumThicknessForInlineSidebars = value;
}

- (signed char)considersWindowMinSizeWhenGrowing
{
    return _flags.considersWindowMinSizeWhenGrowing;
}

- (void)setConsidersWindowMinSizeWhenGrowing:(signed char)value
{
    _flags.considersWindowMinSizeWhenGrowing = value != 0;
}

- (signed char)hidesFirstDivider { return _flags.hidesFirstDivider; }
- (void)setHidesFirstDivider:(signed char)value
{
    _flags.hidesFirstDivider = value != 0;
}
- (signed char)hidesLastDivider { return _flags.hidesLastDivider; }
- (void)setHidesLastDivider:(signed char)value
{
    _flags.hidesLastDivider = value != 0;
}

- (void)insertChildViewController:(NSViewController *)controller
                          atIndex:(long long)index
{
    if (controller == nil)
        return;
    NSSplitViewItem *item = [[NSSplitViewItem alloc] init];
    item.viewController = controller;
    [self insertSplitViewItem:item atIndex:index];
}

- (void)removeChildViewControllerAtIndex:(long long)index
{
    if (index < 0 || (unsigned long long)index >= _splitViewItems.count)
        return;
    [_splitViewItems removeObjectAtIndex:(NSUInteger)index];
}

// TODO: Synchronize child-controller containment and divider policy, overlay,
// edge reveal, and window-resize behavior with the owning window.
@end
