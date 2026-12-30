// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSSplitView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSGeometry.h>
#import <objc/runtime.h>
#include <math.h>
#include <float.h>

static char NSSplitViewOwnerKey;

@implementation NSSplitViewController

- (long long)_arrangedViewIndexForItemIndex:(NSUInteger)itemIndex
{
    long long arrangedIndex = 0;
    NSUInteger limit = MIN(itemIndex, _splitViewItems.count);
    for (NSUInteger index = 0; index < limit; index++) {
        NSSplitViewItem *item = _splitViewItems[index];
        if (item.viewController != nil)
            arrangedIndex++;
    }
    return arrangedIndex;
}

- (void)_removeArrangedViewForController:(NSViewController *)controller
{
    if (_splitView == nil || controller == nil ||
        !controller.isViewLoaded)
        return;
    NSView *view = controller.view;
    if ([_splitView.arrangedSubviews indexOfObjectIdenticalTo:view] ==
        NSNotFound)
        return;
    [_splitView removeArrangedSubview:view];
    [view removeFromSuperview];
}

- (void)_reconcileSplitViewItems:(NSArray *)items
{
    NSMutableArray *replacement = [[NSMutableArray alloc] init];
    NSMutableArray *controllers = [[NSMutableArray alloc] init];

    // A controller may appear only once: child ownership and arranged-view
    // order are both keyed by the controller, not by the item identity.
    for (id candidate in items) {
        if (![candidate isKindOfClass:[NSSplitViewItem class]] ||
            [replacement containsObject:candidate])
            continue;
        NSViewController *candidateController =
            [(NSSplitViewItem *)candidate viewController];
        if (candidateController != nil &&
            [controllers indexOfObjectIdenticalTo:candidateController] !=
                NSNotFound)
            continue;
        [replacement addObject:candidate];
        if (candidateController != nil)
            [controllers addObject:candidateController];
    }

    NSArray *oldItems = _splitViewItems ?: @[];
    NSArray *oldChildren = self.childViewControllers;
    _splitViewItems = replacement;

    // Remove stale item views before changing parent links. Keep children
    // that are still represented by a replacement item.
    for (NSSplitViewItem *item in oldItems) {
        NSViewController *oldController = item.viewController;
        if (oldController != nil &&
            [controllers indexOfObjectIdenticalTo:oldController] ==
                NSNotFound)
            [self _removeArrangedViewForController:oldController];
    }
    for (NSViewController *child in oldChildren) {
        if ([controllers indexOfObjectIdenticalTo:child] == NSNotFound)
            [child removeFromParentViewController];
    }

    for (NSViewController *candidateController in controllers)
        if (candidateController.parentViewController != self)
            [self addChildViewController:candidateController];

    if (_splitView == nil)
        return;
    objc_setAssociatedObject(_splitView, &NSSplitViewOwnerKey,
        self, OBJC_ASSOCIATION_ASSIGN);

    for (NSView *subview in [_splitView.arrangedSubviews copy]) {
        [_splitView removeArrangedSubview:subview];
        [subview removeFromSuperview];
    }
    for (NSViewController *candidateController in controllers)
        [_splitView addArrangedSubview:candidateController.view];
}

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
    objc_setAssociatedObject(view, &NSSplitViewOwnerKey, self,
        OBJC_ASSOCIATION_ASSIGN);
    view.delegate = (id<NSSplitViewDelegate>)self;
    for (NSSplitViewItem *item in _splitViewItems)
        if (item.viewController != nil) {
            [view addArrangedSubview:item.viewController.view];
            [self addChildViewController:item.viewController];
        }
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
    NSSplitView *oldSplitView = _splitView;
    oldSplitView.delegate = nil;
    objc_setAssociatedObject(oldSplitView, &NSSplitViewOwnerKey, nil,
        OBJC_ASSOCIATION_ASSIGN);
    for (NSView *subview in [oldSplitView.arrangedSubviews copy]) {
        [oldSplitView removeArrangedSubview:subview];
        [subview removeFromSuperview];
    }
    _splitView = splitView;
    if (splitView != nil) {
        objc_setAssociatedObject(splitView, &NSSplitViewOwnerKey, self,
            OBJC_ASSOCIATION_ASSIGN);
        splitView.delegate = (id<NSSplitViewDelegate>)self;
    }
    [self _reconcileSplitViewItems:_splitViewItems ?: @[]];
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
    [self _reconcileSplitViewItems:items ?: @[]];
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
    NSViewController *controller = item.viewController;
    if (controller != nil &&
        [self splitViewItemForViewController:controller] != nil)
        return;
    if (controller != nil &&
        (controller == self ||
         ([controller isViewLoaded] &&
          controller.view == self.viewIfLoaded)))
        return;
    // A split-view item has one owning controller. Moving an item between
    // controllers is explicit: detach it from its old owner first.
    for (NSViewController *ancestor = self; ancestor != nil;
         ancestor = ancestor.parentViewController) {
        if (ancestor == controller)
            return;
    }
    if (index < 0)
        index = 0;
    if ((unsigned long long)index > _splitViewItems.count)
        index = (long long)_splitViewItems.count;
    [_splitViewItems insertObject:item atIndex:(NSUInteger)index];
    if (controller != nil)
        [self addChildViewController:controller];
    if (_splitView != nil && controller != nil)
        [_splitView insertArrangedSubview:controller.view
                                  atIndex:[self
                                      _arrangedViewIndexForItemIndex:
                                          (NSUInteger)index]];
}

- (void)removeSplitViewItem:(NSSplitViewItem *)item
{
    NSUInteger index = [_splitViewItems indexOfObjectIdenticalTo:item];
    if (index == NSNotFound)
        return;
    NSViewController *controller = item.viewController;
    [_splitViewItems removeObjectAtIndex:index];
    if (_splitView != nil && controller != nil) {
        NSView *view = controller.view;
        [_splitView removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    if (controller != nil &&
        [self splitViewItemForViewController:controller] == nil)
        [controller removeFromParentViewController];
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
    [_splitView setNeedsDisplay:YES];
}
- (signed char)hidesLastDivider { return _flags.hidesLastDivider; }
- (void)setHidesLastDivider:(signed char)value
{
    _flags.hidesLastDivider = value != 0;
    [_splitView setNeedsDisplay:YES];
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
    NSArray *children = self.childViewControllers;
    if (index < 0 || (unsigned long long)index >= children.count)
        return;
    NSViewController *child = children[(NSUInteger)index];
    NSSplitViewItem *item = [self splitViewItemForViewController:child];
    if (item != nil)
        [self removeSplitViewItem:item];
    else
        [super removeChildViewControllerAtIndex:index];
}

- (NSSplitViewItem *)_itemForArrangedViewAtIndex:(long long)index
{
    if (index < 0)
        return nil;
    NSSplitView *splitView = self.splitView;
    if ((unsigned long long)index >= splitView.arrangedSubviews.count)
        return nil;
    NSView *view = splitView.arrangedSubviews[(NSUInteger)index];
    for (NSSplitViewItem *item in _splitViewItems)
        if (item.viewController.view == view)
            return item;
    return nil;
}

- (double)splitView:(NSSplitView *)splitView
    constrainMinCoordinate:(double)proposedMinimum ofSubviewAt:(long long)index
{
    // The callback coordinate is the divider's leading edge. Preserve the
    // pane's existing origin, and clamp invalid item thicknesses safely.
    NSSplitViewItem *item = [self _itemForArrangedViewAtIndex:index];
    if (item == nil)
        return proposedMinimum;
    NSView *view = splitView.arrangedSubviews[(NSUInteger)index];
    NSRect frame = view.frame;
    double origin = splitView.isVertical ? frame.origin.x : frame.origin.y;
    double minimum = fmax(0.0, item.minimumThickness);
    if (item.isSidebar)
        minimum = fmax(minimum, _minimumThicknessForInlineSidebars);
    return fmax(proposedMinimum, origin + minimum);
}

- (double)splitView:(NSSplitView *)splitView
    constrainMaxCoordinate:(double)proposedMaximum ofSubviewAt:(long long)index
{
    NSSplitViewItem *item = [self _itemForArrangedViewAtIndex:index];
    if (item == nil)
        return proposedMaximum;
    NSView *view = splitView.arrangedSubviews[(NSUInteger)index];
    NSRect frame = view.frame;
    double origin = splitView.isVertical ? frame.origin.x : frame.origin.y;
    double itemMaximum = item.maximumThickness;
    if (!isfinite(itemMaximum) || itemMaximum < 0.0)
        itemMaximum = DBL_MAX;
    double maximum = fmin(proposedMaximum, origin + itemMaximum);
    NSSplitViewItem *trailingItem =
        [self _itemForArrangedViewAtIndex:index + 1];
    if (trailingItem != nil) {
        NSRect bounds = splitView.bounds;
        double end = splitView.isVertical
            ? bounds.origin.x + bounds.size.width
            : bounds.origin.y + bounds.size.height;
        double trailingMinimum = fmax(0.0, trailingItem.minimumThickness);
        if (trailingItem.isSidebar)
            trailingMinimum = fmax(trailingMinimum,
                _minimumThicknessForInlineSidebars);
        double availableEnd = end - splitView.dividerThickness -
            trailingMinimum;
        if (isfinite(availableEnd))
            maximum = fmin(maximum, availableEnd);
    }
    return maximum;
}

- (float)splitView:(NSSplitView *)splitView
    holdingPriorityForViewAtIndex:(long long)index
{
    (void)splitView;
    NSSplitViewItem *item = [self _itemForArrangedViewAtIndex:index];
    return item != nil ? item.holdingPriority : 250.0f;
}

- (signed char)splitView:(NSSplitView *)splitView
    canCollapseSubview:(NSView *)subview
{
    (void)splitView;
    for (NSSplitViewItem *item in _splitViewItems)
        if (item.viewController.view == subview)
            return item.canCollapse;
    return NO;
}

- (signed char)splitView:(NSSplitView *)splitView
    shouldCollapseSubview:(NSView *)subview
    forDoubleClickOnDividerAt:(long long)index
{
    NSUInteger count = splitView.arrangedSubviews.count;
    if (index < 0 || (unsigned long long)index + 1 >= count)
        return NO;
    NSView *leadingView = splitView.arrangedSubviews[(NSUInteger)index];
    NSView *trailingView =
        splitView.arrangedSubviews[(NSUInteger)index + 1];
    if (subview != leadingView && subview != trailingView)
        return NO;
    return [self splitView:splitView canCollapseSubview:subview];
}

- (signed char)splitView:(NSSplitView *)splitView
    doubleClickedOnDividerAtIndex:(long long)index
{
    NSUInteger count = splitView.arrangedSubviews.count;
    if (index < 0 || (unsigned long long)index + 1 >= count)
        return NO;
    NSSplitViewItem *leadingItem =
        [self _itemForArrangedViewAtIndex:index];
    NSSplitViewItem *trailingItem =
        [self _itemForArrangedViewAtIndex:index + 1];
    return (leadingItem != nil && leadingItem.canCollapse) ||
        (trailingItem != nil && trailingItem.canCollapse);
}

- (signed char)splitView:(NSSplitView *)splitView
    shouldHideDividerAtIndex:(long long)index
{
    NSUInteger count = splitView.arrangedSubviews.count;
    if (count < 2 || index < 0 || (unsigned long long)index + 1 >= count)
        return NO;
    return (index == 0 && _flags.hidesFirstDivider) ||
        ((unsigned long long)index + 1 == count - 1 &&
         _flags.hidesLastDivider);
}

- (void)_updateOverlays
{
    if (_splitView == nil)
        return;
    for (NSSplitViewItem *item in _splitViewItems) {
        if (!item.isOverlaid || item.viewController == nil ||
            !item.viewController.isViewLoaded)
            continue;
        // Overlay panes remain in arranged order; the compact implementation
        // does not yet provide Tahoe's window-edge reveal/compositor behavior.
        [item.viewController.view setNeedsDisplay:YES];
    }
}

// TODO: Implement fullscreen edge-hover tracking and animated window resizing.
@end
