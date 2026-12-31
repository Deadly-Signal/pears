// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSSplitView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSGeometry.h>
#import <objc/runtime.h>
#include <math.h>
#include <float.h>

static char NSSplitViewOwnerKey;

@protocol NSSplitViewOverlayAccess
- (void)setOverlaidSidebar:(NSView *)view;
- (void)setOverlaidInspector:(NSView *)view;
@end

@interface NSSplitViewItem (NSSplitViewControllerInspector)
- (signed char)isInspector;
- (void)setCollapsed:(signed char)value animated:(signed char)animated;
@end

@interface NSApplication (NSSplitViewEventMonitors)
- (id)addLocalMonitorForEventsMatchingMask:(NSEventMask)mask
    handler:(NSEvent *(^)(NSEvent *))handler;
- (id)addGlobalMonitorForEventsMatchingMask:(NSEventMask)mask
    handler:(void (^)(NSEvent *))handler;
- (void)removeMonitor:(id)monitor;
@end

@interface NSWindow (NSSplitViewFullscreenState)
- (signed char)isFullscreen;
@end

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
    if (isfinite(value) && value >= 0.0) {
        _minimumThicknessForInlineSidebars = value;
        [_splitView adjustSubviews];
    }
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
    double minimum = isfinite(item.minimumThickness)
        ? fmax(0.0, item.minimumThickness) : 0.0;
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
    return item != nil ? item._effectiveHoldingPriority : 250.0f;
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
    NSSplitViewItem *item = trailingItem.canCollapse ? trailingItem :
        (leadingItem.canCollapse ? leadingItem : nil);
    if (item == nil)
        return NO;
    [self _collapse:!item.isCollapsed splitViewItem:item forceOverlay:NO
        completionHandler:nil];
    return YES;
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
    NSWindow *window = self.view.window;
    for (NSSplitViewItem *item in _splitViewItems) {
        NSViewController *controller = item.viewController;
        if (controller == nil || !controller.isViewLoaded)
            continue;
        NSView *view = controller.view;
        BOOL overlay = item.isOverlaid && !item.isCollapsed;
        if (overlay && window != nil && [window respondsToSelector:
                @selector(setOverlaidSidebar:)]) {
            if (item.isSidebar)
                [(id<NSSplitViewOverlayAccess>)window setOverlaidSidebar:view];
        } else if (item.isSidebar && window != nil &&
                   [window respondsToSelector:@selector(setOverlaidSidebar:)]) {
            [(id<NSSplitViewOverlayAccess>)window setOverlaidSidebar:nil];
        }
        if (overlay && [item isInspector] && window != nil &&
            [window respondsToSelector:@selector(setOverlaidInspector:)])
            [(id<NSSplitViewOverlayAccess>)window setOverlaidInspector:view];
        else if ([item isInspector] && window != nil &&
                 [window respondsToSelector:@selector(setOverlaidInspector:)])
            [(id<NSSplitViewOverlayAccess>)window setOverlaidInspector:nil];
        [view setNeedsDisplay:YES];
    }
}

- (signed char)_canOverlayItem:(NSSplitViewItem *)item
{
    return item != nil && item.canCollapse &&
        (item.isOverlaid || item.isSidebar || [item isInspector]);
}

- (void)_collapse:(signed char)collapse splitViewItem:(NSSplitViewItem *)item
      forceOverlay:(signed char)forceOverlay
 completionHandler:(void (^)(void))handler
{
    if (item == nil || [self splitViewItemForViewController:item.viewController]
            != item) {
        if (handler != nil)
            handler();
        return;
    }
    BOOL collapsed = collapse != 0;
    BOOL useOverlay = !collapsed && (forceOverlay || item.isOverlaid);
    if (useOverlay)
        item.overlaid = YES;
    if (item.viewController.isViewLoaded)
        [item setCollapsed:collapsed animated:YES];
    else
        item.collapsed = collapsed;
    if (collapsed)
        item.overlaid = NO;
    [self _updateOverlays];
    [_splitView adjustSubviews];
    if (self.view.window != nil &&
        [self.view.window respondsToSelector:
            @selector(setFrame:display:animate:)]) {
        NSWindow *window = self.view.window;
        [window setFrame:window.frame display:YES animate:YES];
    }
    if (handler != nil && !item.isAnimating)
        handler();
}

- (void)_uncollapseEdgeRevealItem:(NSSplitViewItem *)item
{
    if (item == nil || !item.revealsOnEdgeHoverInFullscreen ||
        !item.canCollapse)
        return;
    [self _collapse:NO splitViewItem:item forceOverlay:YES
        completionHandler:nil];
}

- (void)_updateHasItemToRevealOnEdgeHover
{
    BOOL hasRevealItem = NO;
    for (NSSplitViewItem *item in _splitViewItems) {
        if (item.revealsOnEdgeHoverInFullscreen && item.canCollapse) {
            hasRevealItem = YES;
            break;
        }
    }
    _flags.hasItemToEdgeReveal = hasRevealItem;
}

- (void)_startObservingEdgeHover
{
    [self _updateHasItemToRevealOnEdgeHover];
    if (!_flags.hasItemToEdgeReveal || _localEdgeHoverEventMonitor != nil ||
        self.view.window == nil)
        return;
    __weak NSSplitViewController *weakSelf = self;
    _localEdgeHoverEventMonitor = [[NSApplication sharedApplication]
        addLocalMonitorForEventsMatchingMask:(1ULL << NSEventTypeMouseMoved)
        handler:^NSEvent *(NSEvent *event) {
            NSSplitViewController *strongSelf = weakSelf;
            if (strongSelf == nil ||
                ![strongSelf.view.window isFullscreen])
                return event;
            NSPoint point = [strongSelf.view convertPoint:event.locationInWindow
                fromView:nil];
            NSRect bounds = strongSelf.view.bounds;
            double edge = strongSelf.splitView.isVertical ? point.x : point.y;
            double extent = strongSelf.splitView.isVertical
                ? bounds.size.width : bounds.size.height;
            if (edge <= 4.0 || edge >= extent - 4.0)
                for (NSSplitViewItem *item in strongSelf->_splitViewItems)
                    if (item.revealsOnEdgeHoverInFullscreen &&
                        item.canCollapse) {
                        [item setCollapsed:NO animated:YES];
                        item.overlaid = YES;
                        [strongSelf _updateOverlays];
                        break;
                    }
            return event;
        }];
    _globalEdgeHoverEventMonitor = [[NSApplication sharedApplication]
        addGlobalMonitorForEventsMatchingMask:(1ULL << NSEventTypeMouseMoved)
        handler:^(NSEvent *event) {
            NSSplitViewController *strongSelf = weakSelf;
            if (strongSelf == nil ||
                ![strongSelf.view.window isFullscreen])
                return;
            NSPoint point = event.locationInWindow;
            NSWindow *window = strongSelf.view.window;
            NSRect frame = window.frame;
            if (point.x <= frame.origin.x + 4.0 ||
                point.x >= NSMaxX(frame) - 4.0 ||
                point.y <= frame.origin.y + 4.0 ||
                point.y >= NSMaxY(frame) - 4.0) {
                for (NSSplitViewItem *item in strongSelf->_splitViewItems)
                    if (item.revealsOnEdgeHoverInFullscreen &&
                        item.canCollapse) {
                        [item setCollapsed:NO animated:YES];
                        item.overlaid = YES;
                        [strongSelf _updateOverlays];
                        break;
                    }
            }
        }];
}

- (void)_stopObservingEdgeHover
{
    NSApplication *application = [NSApplication sharedApplication];
    if (_localEdgeHoverEventMonitor != nil)
        [application removeMonitor:_localEdgeHoverEventMonitor];
    if (_globalEdgeHoverEventMonitor != nil)
        [application removeMonitor:_globalEdgeHoverEventMonitor];
    _localEdgeHoverEventMonitor = nil;
    _globalEdgeHoverEventMonitor = nil;
}

- (void)_didEnterFullscreen:(id)sender
{
    (void)sender;
    [self _startObservingEdgeHover];
}

- (void)_didExitFullscreen:(id)sender
{
    (void)sender;
    [self _stopObservingEdgeHover];
}
@end
