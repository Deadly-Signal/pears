// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitView.h>
#import <AppKit/NSWindow.h>
#import <objc/runtime.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSTimer.h>
#include <float.h>
#include <math.h>

static char PearsPreserveSiblingSizesKey;
static char PearsAnimationStateKey;
static char PearsCollapseAnimationKey;

@interface NSSplitCollapseAnimationState : NSObject
@property(nonatomic, strong) NSTimer *timer;
@property(nonatomic, strong) NSSplitView *splitView;
@property(nonatomic, weak) NSSplitViewItem *item;
@property(nonatomic) long long dividerIndex;
@property(nonatomic) double startPosition;
@property(nonatomic) double endPosition;
@property(nonatomic) double startLength;
@property(nonatomic) double endLength;
@property(nonatomic) double progress;
@end
@implementation NSSplitCollapseAnimationState
@end

@interface NSSplitViewItem (NSSplitViewPrivate)
- (void)_setWrapperView:(id)view;
- (id)_splitViewController;
- (void)setCollapsed:(signed char)value animated:(signed char)animated;
@end

@interface NSObject (NSSplitViewItemCollapseCallbacks)
- (void)splitViewItem:(NSSplitViewItem *)item
    willChangeCollapsed:(signed char)collapsed animated:(signed char)animated;
- (void)splitViewItem:(NSSplitViewItem *)item
    didChangeCollapsed:(signed char)collapsed animated:(signed char)animated;
- (void)splitViewItem:(NSSplitViewItem *)item
    isChangingCollapsed:(signed char)collapsed animated:(signed char)animated;
@end

static NSSplitViewController *NSSplitViewItemOwner(NSSplitViewItem *item)
{
    NSViewController *controller = item.viewController;
    id parent = controller.parentViewController;
    return [parent isKindOfClass:[NSSplitViewController class]] ? parent : nil;
}

static double NSSplitViewItemNormalizeThickness(double value, double fallback)
{
    if (isnan(value) || value < 0.0)
        return fallback;
    return value;
}

@implementation NSSplitViewItem

+ (instancetype)splitViewItemWithViewController:(NSViewController *)controller
{
    NSSplitViewItem *item = [[self alloc] init];
    item.viewController = controller;
    item->_behavior = NSSplitViewItemBehaviorDefault;
    return item;
}
+ (instancetype)sidebarWithViewController:(NSViewController *)controller
{
    NSSplitViewItem *item = [self splitViewItemWithViewController:controller];
    item->_behavior = NSSplitViewItemBehaviorSidebar;
    return item;
}
+ (instancetype)contentListWithViewController:(NSViewController *)controller
{
    NSSplitViewItem *item = [self splitViewItemWithViewController:controller];
    item->_behavior = NSSplitViewItemBehaviorContentList;
    return item;
}
+ (instancetype)inspectorWithViewController:(NSViewController *)controller
{
    NSSplitViewItem *item = [self splitViewItemWithViewController:controller];
    item->_behavior = NSSplitViewItemBehaviorInspector;
    return item;
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _holdingPriority = 250.0f;
        _minimumThickness = 0.0;
        _maximumThickness = DBL_MAX;
        _automaticMaximumThickness = DBL_MAX;
        _preferredThicknessFraction = 0.0;
        _flags.canCollapse = 1;
    }
    return self;
}

- (NSViewController *)viewController { return _viewController; }
- (void)setViewController:(NSViewController *)controller
{
    if (_viewController == controller)
        return;
    _viewController = controller;
    [self _didChangeCollapsed];
}
- (long long)behavior { return _behavior; }
- (signed char)isCollapsed { return _flags.collapsed; }
- (void)setCollapsed:(signed char)value
{
    BOOL collapsed = value != 0;
    if (collapsed && !_flags.canCollapse)
        return;
    if (_flags.collapsed == collapsed)
        return;
    NSSplitViewController *owner = NSSplitViewItemOwner(self);
    SEL willChange = @selector(splitViewItem:willChangeCollapsed:animated:);
    if ([owner respondsToSelector:willChange])
        [(id)owner splitViewItem:self willChangeCollapsed:collapsed
            animated:NO];
    _flags.collapsed = collapsed;
    [self _didChangeCollapsed];
    SEL didChange = @selector(splitViewItem:didChangeCollapsed:animated:);
    if ([owner respondsToSelector:didChange])
        [(id)owner splitViewItem:self didChangeCollapsed:collapsed
            animated:NO];
}
- (signed char)canCollapse { return _flags.canCollapse; }
- (void)setCanCollapse:(signed char)value
{
    BOOL canCollapse = value != 0;
    if (_flags.canCollapse == canCollapse)
        return;
    _flags.canCollapse = canCollapse;
    if (!canCollapse && _flags.collapsed)
        self.collapsed = NO;
}
- (long long)collapseBehavior { return _collapseBehavior; }
- (void)setCollapseBehavior:(long long)value { _collapseBehavior = value; }
- (double)minimumThickness { return _minimumThickness; }
- (void)setMinimumThickness:(double)value
{
    _minimumThickness = NSSplitViewItemNormalizeThickness(value, 0.0);
    if (_maximumThickness < _minimumThickness)
        _maximumThickness = _minimumThickness;
}
- (double)maximumThickness { return _maximumThickness; }
- (void)setMaximumThickness:(double)value
{
    _maximumThickness = NSSplitViewItemNormalizeThickness(value, DBL_MAX);
    if (_maximumThickness < _minimumThickness)
        _minimumThickness = _maximumThickness;
}
- (double)automaticMaximumThickness { return _automaticMaximumThickness; }
- (void)setAutomaticMaximumThickness:(double)value
{
    _automaticMaximumThickness = NSSplitViewItemNormalizeThickness(value, DBL_MAX);
    if (_automaticMaximumThickness < _minimumThickness)
        _automaticMaximumThickness = _minimumThickness;
    if (_automaticMaximumThickness > _maximumThickness)
        _automaticMaximumThickness = _maximumThickness;
}
- (double)preferredThicknessFraction { return _preferredThicknessFraction; }
- (void)setPreferredThicknessFraction:(double)value
{
    if (isfinite(value))
        _preferredThicknessFraction = fmin(1.0, fmax(0.0, value));
}
- (float)holdingPriority { return _holdingPriority; }
- (void)setHoldingPriority:(float)value
{
    if (isfinite(value) && value > 0.0f) {
        _holdingPriority = value;
        NSSplitViewController *owner = NSSplitViewItemOwner(self);
        [owner.splitView adjustSubviews];
    }
}
- (NSNumber *)_overrideHoldingPriority
{
    return _overrideHoldingPriority;
}
- (void)_setOverrideHoldingPriority:(NSNumber *)priority
{
    if (_overrideHoldingPriority == priority ||
        [_overrideHoldingPriority isEqual:priority])
        return;
    _overrideHoldingPriority = priority;
    NSSplitViewController *owner = NSSplitViewItemOwner(self);
    [owner.splitView adjustSubviews];
}
- (float)_effectiveHoldingPriority
{
    NSNumber *override = self._overrideHoldingPriority;
    return override != nil ? override.floatValue : self.holdingPriority;
}
- (NSAppearance *)appearance { return _appearance; }
- (void)setAppearance:(NSAppearance *)value { _appearance = value; }
- (NSAppearance *)effectiveAppearance { return _appearance; }
- (signed char)wantsFloatingAppearance { return _flags.wantsFloatingAppearance; }
- (void)setWantsFloatingAppearance:(signed char)value
{
    _flags.wantsFloatingAppearance = value != 0;
}
- (NSView *)accessoryView { return (NSView *)_legacyAccessoryViewController; }
- (void)setAccessoryView:(NSView *)view { _legacyAccessoryViewController = view; }
- (signed char)isSpringLoaded { return _flags.springLoaded; }
- (void)setSpringLoaded:(signed char)value { _flags.springLoaded = value != 0; }
- (signed char)canCollapseFromWindowResize
{
    return _flags.canCollapseFromWindowResize;
}
- (void)setCanCollapseFromWindowResize:(signed char)value
{
    _flags.canCollapseFromWindowResize = value != 0;
}
- (signed char)allowsFullHeightLayout
{
    return _flags.allowsFullHeightLayout;
}
- (void)setAllowsFullHeightLayout:(signed char)value
{
    _flags.allowsFullHeightLayout = value != 0;
}
- (long long)titlebarSeparatorStyle { return _titlebarSeparatorStyle; }
- (void)setTitlebarSeparatorStyle:(long long)value
{
    _titlebarSeparatorStyle = value;
}
- (signed char)automaticallyAdjustsSafeAreaInsets
{
    return _flags.automaticallyAdjustsSafeAreaInsets;
}
- (void)setAutomaticallyAdjustsSafeAreaInsets:(signed char)value
{
    _flags.automaticallyAdjustsSafeAreaInsets = value != 0;
}
- (NSArray *)topAlignedAccessoryViewControllers
{
    return _topAlignedAccessoryViewControllers ?: @[];
}
- (void)setTopAlignedAccessoryViewControllers:(NSArray *)controllers
{
    _topAlignedAccessoryViewControllers = controllers != nil
        ? [controllers mutableCopy] : nil;
}
- (NSArray *)bottomAlignedAccessoryViewControllers
{
    return _bottomAlignedAccessoryViewControllers ?: @[];
}
- (void)setBottomAlignedAccessoryViewControllers:(NSArray *)controllers
{
    _bottomAlignedAccessoryViewControllers = controllers != nil
        ? [controllers mutableCopy] : nil;
}
- (NSDictionary *)animations { return _animationsDictionary ?: @{}; }
- (void)setAnimations:(NSDictionary *)value
{
    _animationsDictionary = [value copy];
}
- (signed char)isOverlaid { return _flags.isOverlaid; }
- (void)setOverlaid:(signed char)value { _flags.isOverlaid = value != 0; }
- (signed char)isSidebar
{
    return _behavior == NSSplitViewItemBehaviorSidebar;
}
- (signed char)isInspector
{
    return _behavior == NSSplitViewItemBehaviorInspector;
}
- (void)setSidebar:(signed char)value
{
    self.behavior = value ? NSSplitViewItemBehaviorSidebar
                          : NSSplitViewItemBehaviorDefault;
}
- (signed char)revealsOnEdgeHoverInFullscreen
{
    return _flags.revealsOnEdgeHoverInFullscreen;
}
- (void)setRevealsOnEdgeHoverInFullscreen:(signed char)value
{
    _flags.revealsOnEdgeHoverInFullscreen = value != 0;
    NSSplitViewController *owner = NSSplitViewItemOwner(self);
    if ([owner respondsToSelector:@selector(_updateHasItemToRevealOnEdgeHover)])
        [owner performSelector:@selector(_updateHasItemToRevealOnEdgeHover)];
}
- (signed char)prefersPreservingSiblingSizesOnCollapse
{
    return [objc_getAssociatedObject(self, &PearsPreserveSiblingSizesKey)
        boolValue];
}
- (void)setPrefersPreservingSiblingSizesOnCollapse:(signed char)value
{
    objc_setAssociatedObject(self, &PearsPreserveSiblingSizesKey,
        @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (double)minimumSize { return self.minimumThickness; }
- (void)setMinimumSize:(double)value { self.minimumThickness = value; }
- (double)maximumSize { return self.maximumThickness; }
- (void)setMaximumSize:(double)value { self.maximumThickness = value; }
- (double)automaticMaximumSize { return self.automaticMaximumThickness; }
- (void)setAutomaticMaximumSize:(double)value
{
    self.automaticMaximumThickness = value;
}
- (double)preferredSizeRatio { return self.preferredThicknessFraction; }
- (void)setPreferredSizeRatio:(double)value
{
    self.preferredThicknessFraction = value;
}
- (void)addTopAlignedAccessoryViewController:(id)controller
{
    [self insertTopAlignedAccessoryViewController:controller
                                           atIndex:(long long)self.topAlignedAccessoryViewControllers.count];
}
- (void)addBottomAlignedAccessoryViewController:(id)controller
{
    [self insertBottomAlignedAccessoryViewController:controller
                                              atIndex:(long long)self.bottomAlignedAccessoryViewControllers.count];
}
- (void)insertTopAlignedAccessoryViewController:(id)controller
                                          atIndex:(long long)index
{
    if (controller == nil)
        return;
    NSMutableArray *items = _topAlignedAccessoryViewControllers;
    if (items == nil) {
        items = [[NSMutableArray alloc] init];
        _topAlignedAccessoryViewControllers = items;
    }
    if (index < 0 || (unsigned long long)index > items.count ||
        [items containsObject:controller])
        return;
    [items insertObject:controller atIndex:(NSUInteger)index];
}
- (void)insertBottomAlignedAccessoryViewController:(id)controller
                                            atIndex:(long long)index
{
    if (controller == nil)
        return;
    NSMutableArray *items = _bottomAlignedAccessoryViewControllers;
    if (items == nil) {
        items = [[NSMutableArray alloc] init];
        _bottomAlignedAccessoryViewControllers = items;
    }
    if (index < 0 || (unsigned long long)index > items.count ||
        [items containsObject:controller])
        return;
    [items insertObject:controller atIndex:(NSUInteger)index];
}
- (void)removeTopAlignedAccessoryViewControllerAtIndex:(long long)index
{
    if (index >= 0 && index < (long long)_topAlignedAccessoryViewControllers.count)
        [_topAlignedAccessoryViewControllers removeObjectAtIndex:(NSUInteger)index];
}
- (void)removeBottomAlignedAccessoryViewControllerAtIndex:(long long)index
{
    if (index >= 0 &&
        index < (long long)_bottomAlignedAccessoryViewControllers.count)
        [_bottomAlignedAccessoryViewControllers
            removeObjectAtIndex:(NSUInteger)index];
}
- (void)setBehavior:(long long)value
{
    if (value < NSSplitViewItemBehaviorDefault ||
        value > NSSplitViewItemBehaviorInspector || _behavior == value)
        return;
    _behavior = value;
}

- (signed char)_isEffectivelyCollapsed
{
    return _flags.collapsed || !_flags.canCollapse;
}

- (void)_didChangeCollapsed
{
    NSSplitViewController *owner = NSSplitViewItemOwner(self);
    if (owner != nil) {
        NSView *view = self.viewController.isViewLoaded ?
            self.viewController.view : nil;
        NSUInteger index = [owner.splitView.arrangedSubviews
            indexOfObjectIdenticalTo:view];
        if (index != NSNotFound)
            [owner.splitView adjustSubviews];
        if ([owner respondsToSelector:@selector(_updateOverlays)])
            [owner performSelector:@selector(_updateOverlays)];
    }
    id wrapper = _wrapperView;
    if (wrapper != nil && [wrapper respondsToSelector:@selector(setNeedsLayout:)])
        [wrapper setNeedsLayout:YES];
}

- (void)_setWrapperView:(id)view { _wrapperView = view; }
- (id)_splitViewController { return NSSplitViewItemOwner(self); }
- (void)_markAnimationStart
{
    _currentAnimationCount++;
    objc_setAssociatedObject(self, &PearsAnimationStateKey, @YES,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)_markAnimationEnd
{
    if (_currentAnimationCount > 0)
        _currentAnimationCount--;
    if (_currentAnimationCount == 0)
        objc_setAssociatedObject(self, &PearsAnimationStateKey, nil,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (signed char)isAnimating
{
    return _currentAnimationCount > 0 ||
        [objc_getAssociatedObject(self, &PearsAnimationStateKey) boolValue];
}
- (signed char)_canLiveCollapse
{
    return self.canCollapse && self.viewController.isViewLoaded &&
        self.viewController.view.superview != nil;
}
- (void)_setCollapsed:(signed char)value { self.collapsed = value; }
- (void)setCollapsed:(signed char)value animated:(signed char)animated
{
    NSSplitViewController *owner = NSSplitViewItemOwner(self);
    BOOL collapsed = value != 0;
    if (_flags.collapsed == collapsed || (collapsed && !self.canCollapse))
        return;
    SEL changing = @selector(splitViewItem:isChangingCollapsed:animated:);
    if ([owner respondsToSelector:changing])
        [(id)owner splitViewItem:self isChangingCollapsed:collapsed
            animated:animated != 0];
    SEL willChange = @selector(splitViewItem:willChangeCollapsed:animated:);
    if ([owner respondsToSelector:willChange])
        [(id)owner splitViewItem:self willChangeCollapsed:collapsed
            animated:animated != 0];
    NSView *view = self.viewController.isViewLoaded ?
        self.viewController.view : nil;
    NSSplitView *splitView = owner.splitView;
    if (view == nil || splitView == nil) {
        self.collapsed = collapsed;
        SEL didChange = @selector(splitViewItem:didChangeCollapsed:animated:);
        if ([owner respondsToSelector:didChange])
            [(id)owner splitViewItem:self didChangeCollapsed:collapsed
                animated:animated != 0];
        return;
    }
    NSUInteger viewIndex = [splitView.arrangedSubviews
        indexOfObjectIdenticalTo:view];
    NSRect originalFrame = view != nil ? view.frame : NSZeroRect;
    double oldPosition = viewIndex != NSNotFound &&
        viewIndex + 1 < splitView.arrangedSubviews.count
        ? [splitView positionOfDividerAtIndex:(long long)viewIndex] : 0.0;
    double originalLength = splitView.isVertical
        ? originalFrame.size.width : originalFrame.size.height;
    NSSplitCollapseAnimationState *previous =
        objc_getAssociatedObject(self, &PearsCollapseAnimationKey);
    [previous.timer invalidate];
    if (previous != nil) {
        [self _markAnimationEnd];
        objc_setAssociatedObject(self, &PearsCollapseAnimationKey, nil,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (animated && viewIndex != NSNotFound &&
        viewIndex + 1 < splitView.arrangedSubviews.count)
        [view setFrame:originalFrame];
    self.collapsed = collapsed;
    double newPosition = viewIndex != NSNotFound &&
        viewIndex + 1 < splitView.arrangedSubviews.count
        ? [splitView positionOfDividerAtIndex:(long long)viewIndex] : 0.0;
    if (animated && viewIndex != NSNotFound &&
        viewIndex + 1 < splitView.arrangedSubviews.count) {
        if (isfinite(oldPosition) && isfinite(newPosition)) {
            [splitView setPosition:oldPosition ofDividerAtIndex:(long long)viewIndex];
            NSSplitCollapseAnimationState *state =
                [[NSSplitCollapseAnimationState alloc] init];
            state.splitView = splitView;
            state.item = self;
            state.dividerIndex = (long long)viewIndex;
            state.startPosition = oldPosition;
            state.endPosition = newPosition;
            state.startLength = originalLength;
            state.endLength = splitView.isVertical
                ? view.frame.size.width : view.frame.size.height;
            state.progress = 0.0;
            [self _markAnimationStart];
            objc_setAssociatedObject(self, &PearsCollapseAnimationKey, state,
                OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            __weak NSSplitCollapseAnimationState *weakState = state;
            state.timer = [NSTimer scheduledTimerWithTimeInterval:1.0 / 60.0
                repeats:YES block:^(NSTimer *timer) {
                    NSSplitCollapseAnimationState *active = weakState;
                    NSSplitViewItem *item = active.item;
                    if (active == nil || item == nil ||
                        objc_getAssociatedObject(item,
                            &PearsCollapseAnimationKey) != active) {
                        [timer invalidate];
                        return;
                    }
                    active.progress = fmin(1.0, active.progress + 1.0 / 15.0);
                    double eased = active.progress * active.progress *
                        (3.0 - 2.0 * active.progress);
                    double position = active.startPosition +
                        (active.endPosition - active.startPosition) * eased;
                    NSRect frame = item.viewController.view.frame;
                    double length = active.startLength +
                        (active.endLength - active.startLength) * eased;
                    if (active.splitView.isVertical)
                        frame.size.width = length;
                    else
                        frame.size.height = length;
                    [item.viewController.view setFrame:frame];
                    [active.splitView setPosition:position
                        ofDividerAtIndex:active.dividerIndex];
                    if (active.progress >= 1.0) {
                        [timer invalidate];
                        [item _markAnimationEnd];
                        objc_setAssociatedObject(item, &PearsCollapseAnimationKey,
                            nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                    }
                }];
            SEL didChange = @selector(splitViewItem:didChangeCollapsed:animated:);
            if ([owner respondsToSelector:didChange])
                [(id)owner splitViewItem:self didChangeCollapsed:collapsed
                    animated:YES];
            return;
        }
    }
    if (animated && owner.splitView.window != nil &&
        [owner.splitView.window respondsToSelector:@selector(setFrame:display:animate:)]) {
        NSWindow *window = owner.splitView.window;
        [window setFrame:window.frame display:YES animate:YES];
    }
    SEL didChange = @selector(splitViewItem:didChangeCollapsed:animated:);
    if ([owner respondsToSelector:didChange])
        [(id)owner splitViewItem:self didChangeCollapsed:collapsed
            animated:animated != 0];
}
- (void)_uncollapsePreferringOverlay
{
    if (self.canCollapse)
        self.collapsed = NO;
}
@end
