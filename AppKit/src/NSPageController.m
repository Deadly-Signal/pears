// SPDX-License-Identifier: MIT
#import <AppKit/NSPageController.h>
#import <AppKit/NSView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSAnimation.h>
#import <Foundation/NSTimer.h>
#import <limits.h>
#import <math.h>
#import <objc/runtime.h>
#import <objc/message.h>

static const NSUInteger NSPageControllerMaximumCachedControllersPerIdentifier = 4;
static const NSUInteger NSPageControllerMaximumCachedSnapshots = 8;
static const void *NSPageControllerSnapshotAccessOrderKey =
    &NSPageControllerSnapshotAccessOrderKey;
static const void *NSPageControllerSnapshotAccessCounterKey =
    &NSPageControllerSnapshotAccessCounterKey;
static const void *NSPageControllerTransitionStateKey =
    &NSPageControllerTransitionStateKey;

@interface NSPageControllerTransitionState : NSObject
@property(nonatomic, strong) NSViewController *sourceController;
@property(nonatomic, strong) NSViewController *destinationController;
@property(nonatomic, strong) id destinationObject;
@property(nonatomic) long long sourceIndex;
@property(nonatomic) long long destinationIndex;
@property(nonatomic) long long direction;
@property(nonatomic) double accumulatedDelta;
@property(nonatomic) BOOL active;
@property(nonatomic) BOOL live;
@property(nonatomic) double progress;
@property(nonatomic, strong) NSView *sourceImageView;
@property(nonatomic, strong) NSView *destinationImageView;
@property(nonatomic, strong) NSTimer *timer;
@property(nonatomic) NSRect sourceFrame;
@property(nonatomic) NSRect destinationFrame;
@property(nonatomic) double duration;
@property(nonatomic) NSTimeInterval startTime;
@end
@implementation NSPageControllerTransitionState
@end

static void NSPageControllerEnsureSnapshotSlots(NSMutableArray *snapshots,
    NSUInteger count)
{
    while (snapshots.count < count)
        [snapshots addObject:[NSNull null]];
    while (snapshots.count > count)
        [snapshots removeLastObject];
}

static NSMutableDictionary *NSPageControllerSnapshotAccessOrder(
    NSPageController *controller, BOOL create)
{
    NSMutableDictionary *order = objc_getAssociatedObject(controller,
        NSPageControllerSnapshotAccessOrderKey);
    if (order == nil && create) {
        order = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(controller, NSPageControllerSnapshotAccessOrderKey,
            order, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return order;
}

static void NSPageControllerTouchSnapshot(NSPageController *controller,
    NSUInteger index)
{
    NSNumber *counter = objc_getAssociatedObject(controller,
        NSPageControllerSnapshotAccessCounterKey);
    unsigned long long next = counter != nil ? counter.unsignedLongLongValue : 0;
    if (next != ULLONG_MAX)
        next++;
    else {
        // Rare counter wrap: compact current access stamps before continuing.
        NSMutableDictionary *order =
            NSPageControllerSnapshotAccessOrder(controller, YES);
        NSArray *keys = [order.allKeys sortedArrayUsingComparator:
            ^NSComparisonResult(id left, id right) {
                return [order[left] compare:order[right]];
            }];
        unsigned long long stamp = 0;
        for (id key in keys)
            order[key] = @(++stamp);
        next = stamp + 1;
    }
    objc_setAssociatedObject(controller, NSPageControllerSnapshotAccessCounterKey,
        @(next), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSPageControllerSnapshotAccessOrder(controller, YES)[@(index)] = @(next);
}

static void NSPageControllerCacheSnapshot(NSPageController *controller,
    NSMutableArray *snapshots, NSUInteger index, id snapshot)
{
    if (snapshot == nil || index == NSUIntegerMax)
        return;
    NSPageControllerEnsureSnapshotSlots(snapshots, index + 1);
    [snapshots replaceObjectAtIndex:index withObject:snapshot];
    NSPageControllerTouchSnapshot(controller, index);
    NSUInteger cachedCount = 0;
    for (id cachedSnapshot in snapshots) {
        if (cachedSnapshot != [NSNull null])
            cachedCount++;
    }
    NSMutableDictionary *order =
        NSPageControllerSnapshotAccessOrder(controller, YES);
    while (cachedCount > NSPageControllerMaximumCachedSnapshots) {
        NSUInteger evictedIndex = NSNotFound;
        unsigned long long oldestAccess = ULLONG_MAX;
        for (NSUInteger candidate = 0; candidate < snapshots.count;
            candidate++) {
            if (candidate != index &&
                snapshots[candidate] != [NSNull null]) {
                unsigned long long access =
                    [order[@(candidate)] unsignedLongLongValue];
                if (access < oldestAccess) {
                    oldestAccess = access;
                    evictedIndex = candidate;
                }
            }
        }
        if (evictedIndex == NSNotFound)
            break;
        [snapshots replaceObjectAtIndex:evictedIndex withObject:[NSNull null]];
        [order removeObjectForKey:@(evictedIndex)];
        cachedCount--;
    }
}

static BOOL NSPageControllerHasForwardObject(long long selectedIndex,
    NSUInteger objectCount)
{
    // Compare against the final valid slot without incrementing a signed
    // index; selectedIndex + 1 can overflow for hostile/stale UI state.
    return selectedIndex >= 0 && objectCount > 0 &&
        (unsigned long long)selectedIndex < (unsigned long long)objectCount - 1;
}

static double NSPageControllerEaseProgress(id timingFunction, double progress)
{
    progress = fmin(1.0, fmax(0.0, progress));
    if (timingFunction == nil || ![timingFunction respondsToSelector:
        @selector(getControlPointAtIndex:values:)])
        return progress * progress * (3.0 - 2.0 * progress);
    float p1[2] = { 0.25f, 0.1f };
    float p2[2] = { 0.25f, 1.0f };
    void (*getPoint)(id, SEL, NSUInteger, float *) =
        (void (*)(id, SEL, NSUInteger, float *))objc_msgSend;
    getPoint(timingFunction, @selector(getControlPointAtIndex:values:), 1, p1);
    getPoint(timingFunction, @selector(getControlPointAtIndex:values:), 2, p2);
    for (NSUInteger index = 0; index < 2; index++) {
        if (!isfinite((double)p1[index]) || !isfinite((double)p2[index]) ||
            p1[index] < 0.0 || p1[index] > 1.0 ||
            p2[index] < 0.0 || p2[index] > 1.0)
            return progress * progress * (3.0 - 2.0 * progress);
    }
    double parameter = progress;
    for (NSUInteger iteration = 0; iteration < 8; iteration++) {
        double inverse = 1.0 - parameter;
        double x = 3.0 * inverse * inverse * parameter * p1[0] +
            3.0 * inverse * parameter * parameter * p2[0] +
            parameter * parameter * parameter;
        double derivative = 3.0 * inverse * inverse * p1[0] +
            6.0 * inverse * parameter * (p2[0] - p1[0]) +
            3.0 * parameter * parameter * (1.0 - p2[0]);
        if (fabs(derivative) < 1e-7)
            break;
        parameter = fmin(1.0, fmax(0.0, parameter - (x - progress) /
            derivative));
    }
    double inverse = 1.0 - parameter;
    return 3.0 * inverse * inverse * parameter * p1[1] +
        3.0 * inverse * parameter * parameter * p2[1] +
        parameter * parameter * parameter;
}

@protocol PearsUserInterfaceActionItem
- (SEL)action;
@end

@implementation NSPageController

- (NSRect)_frameForRepresentedObject:(id)object defaultFrame:(NSRect)frame
{
    if (!_pcDelegateFlags.delegateRespondsToFrameForRepresentedObject)
        return frame;
    return [_delegate pageController:self frameForRepresentedObject:object];
}

- (instancetype)init
{
    self = [super init];
    if (self) {
        _arrangedObjects = [[NSMutableArray alloc] init];
        _snapshots = [[NSMutableArray alloc] init];
        _reuseQueue = [[NSMutableDictionary alloc] init];
        _templateCache = [[NSMutableDictionary alloc] init];
        _selectedIndex = -1;
        objc_setAssociatedObject(self, NSPageControllerTransitionStateKey,
            [[NSPageControllerTransitionState alloc] init],
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

- (instancetype)initWithNibName:(NSString *)name bundle:(NSBundle *)bundle
{
    self = [super initWithNibName:name bundle:bundle];
    if (self) {
        _arrangedObjects = [[NSMutableArray alloc] init];
        _snapshots = [[NSMutableArray alloc] init];
        _reuseQueue = [[NSMutableDictionary alloc] init];
        _templateCache = [[NSMutableDictionary alloc] init];
        _selectedIndex = -1;
        objc_setAssociatedObject(self, NSPageControllerTransitionStateKey,
            [[NSPageControllerTransitionState alloc] init],
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

- (NSArray *)arrangedObjects { return [_arrangedObjects copy]; }

- (void)setArrangedObjects:(NSArray *)objects
{
    NSArray *oldObjects = [_arrangedObjects copy] ?: @[];
    NSArray *oldSnapshots = [_snapshots copy] ?: @[];
    NSMutableArray *replacement = [[NSMutableArray alloc] init];
    for (id object in objects ?: @[]) {
        if (object == nil || [object isKindOfClass:[NSNull class]])
            continue;
        [replacement addObject:object];
    }
    _arrangedObjects = replacement;
    NSMutableArray *replacementSnapshots = [[NSMutableArray alloc] init];
    for (id object in replacement) {
        NSUInteger oldIndex = [oldObjects indexOfObjectIdenticalTo:object];
        id snapshot = oldIndex != NSNotFound && oldIndex < oldSnapshots.count
            ? oldSnapshots[oldIndex] : [NSNull null];
        [replacementSnapshots addObject:snapshot ?: [NSNull null]];
    }
    _snapshots = replacementSnapshots;
    [NSPageControllerSnapshotAccessOrder(self, YES) removeAllObjects];
    [_reuseQueue removeAllObjects];
    long long previousIndex = _selectedIndex;
    if (replacement.count == 0) {
        _selectedIndex = -1;
        self.currentIdentifier = nil;
        self.selectedViewController = nil;
    } else {
        long long index = previousIndex;
        if (index < 0)
            index = 0;
        if ((unsigned long long)index >= replacement.count)
            index = (long long)replacement.count - 1;
        // Re-resolve the retained selection against the replacement model.
        _selectedIndex = -1;
        self.selectedIndex = index;
    }
}

- (id)_cachedSnapshotForIndex:(NSUInteger)index
{
    if (index >= _snapshots.count)
        return nil;
    id snapshot = _snapshots[index];
    if (snapshot == [NSNull null])
        return nil;
    NSPageControllerTouchSnapshot(self, index);
    return snapshot;
}

- (void)_cacheSnapshot:(id)snapshot forIndex:(NSUInteger)index
{
    if (index >= _arrangedObjects.count)
        return;
    NSPageControllerCacheSnapshot(self, _snapshots, index, snapshot);
}

- (long long)selectedIndex { return _selectedIndex; }

- (void)setSelectedIndex:(long long)index
{
    if (index < 0 || (unsigned long long)index >= _arrangedObjects.count)
        return;
    if (_selectedIndex == index && _selectedViewController != nil)
        return;
    id object = _arrangedObjects[(NSUInteger)index];
    NSString *identifier = nil;
    if (_pcDelegateFlags.delegateRespondsToIdentifierForRepresentedObject)
        identifier = [_delegate pageController:self
            identifierForRepresentedObject:object];
    if (identifier == nil)
        identifier = [object description];

    if ([(id)_delegate respondsToSelector:
        @selector(pageController:willSelectObject:)])
        [_delegate pageController:self willSelectObject:object];
    if ([(id)_delegate respondsToSelector:
        @selector(pageController:willTransitionToObject:)])
        [(id)_delegate pageController:self willTransitionToObject:object];
    // A delegate may replace the model while handling either preselection
    // callback. Do not commit a stale index/object pair after that mutation.
    if ((unsigned long long)index >= _arrangedObjects.count ||
        _arrangedObjects[(NSUInteger)index] != object) {
        NSUInteger replacementIndex = [_arrangedObjects indexOfObject:object];
        if (replacementIndex == NSNotFound)
            return;
        index = (long long)replacementIndex;
    }

    NSViewController *controller = nil;
    if (!self.dontCacheViewControllers && identifier != nil) {
        NSMutableArray *cachedControllers = _reuseQueue[identifier];
        if (cachedControllers.count > 0) {
            controller = [cachedControllers lastObject];
            [cachedControllers removeLastObject];
            if (cachedControllers.count == 0)
                [_reuseQueue removeObjectForKey:identifier];
        }
    }
    if (controller != nil && controller.view == nil)
        controller = nil;
    if (identifier != nil &&
        _pcDelegateFlags.delegateRespondsToViewControllerForIdentifier &&
        controller == nil) {
        NSViewController *candidate = [_delegate pageController:self
            viewControllerForIdentifier:identifier];
        // Tahoe only accepts a delegate-produced controller when it has a
        // usable view; a nil candidate falls through to a plain controller.
        if (candidate.view != nil)
            controller = candidate;
    }
    if (controller == nil)
        controller = [[NSViewController alloc] init];
    if (_pcDelegateFlags.delegateRespondsToPrepareView)
        [_delegate pageController:self prepareViewController:controller
            withObject:object];
    _selectedIndex = index;
    self.selectedViewController = controller;
    self.currentIdentifier = identifier;
    if ([(id)_delegate respondsToSelector:
        @selector(pageController:didSelectObject:)])
        [_delegate pageController:self didSelectObject:object];
    if (_pcDelegateFlags.delegateRespondsToDidTransition)
        [_delegate pageController:self didTransitionToObject:object];
}

// Keep the public property path and the animator path on the same selection
// implementation; the animated flag is reserved for transition composition.
- (void)_navigateToIndex:(long long)index animated:(signed char)animated
{
    if (index < 0 || (unsigned long long)index >= _arrangedObjects.count)
        return;
    if (index == _selectedIndex)
        return;
    NSPageControllerTransitionState *state =
        objc_getAssociatedObject(self, NSPageControllerTransitionStateKey);
    if (state.active)
        [self completeTransition];
    state.sourceController = _selectedViewController;
    state.sourceIndex = _selectedIndex;
    state.destinationIndex = index;
    state.destinationObject = _arrangedObjects[(NSUInteger)index];
    state.direction = index > _selectedIndex ? 1 : -1;
    state.active = YES;
    state.live = NO;
    // Retain the outgoing controller until completion; selection itself is
    // synchronous, matching the framework's model update ordering.
    self.selectedIndex = index;
    state.destinationController = _selectedViewController;
    NSView *sourceView = state.sourceController.viewIfLoaded;
    NSView *destinationView = state.destinationController.viewIfLoaded;
    if (animated && sourceView != nil && destinationView != nil &&
        _contentView != nil) {
        // Keep the outgoing content visible beneath the destination snapshot
        // hierarchy while callers drive animator progress.
        if (sourceView.superview == _contentView)
            [sourceView removeFromSuperview];
        [self _animateView:sourceView frame:sourceView.frame
            toView:destinationView frame:destinationView.frame
            direction:state.direction];
    } else if (sourceView != nil && sourceView.superview == _contentView) {
        [sourceView removeFromSuperview];
    }
    if (!animated)
        [self completeTransition];
}

- (NSViewController *)selectedViewController { return _selectedViewController; }

- (void)setSelectedViewController:(NSViewController *)controller
{
    if (_selectedViewController == controller)
        return;
    NSViewController *oldController = _selectedViewController;
    if (oldController != nil && !self.dontCacheViewControllers &&
        _currentIdentifier != nil && oldController != controller) {
        NSMutableArray *cachedControllers = _reuseQueue[_currentIdentifier];
        if (cachedControllers == nil) {
            cachedControllers = [[NSMutableArray alloc] init];
            _reuseQueue[_currentIdentifier] = cachedControllers;
        }
        // Retain a small MRU stack per identifier. A page controller may
        // revisit many distinct identifiers over its lifetime, so bound both
        // the depth of each stack and the lifetime of its oldest controllers.
        if (oldController.viewIfLoaded != nil) {
            [cachedControllers addObject:oldController];
            while (cachedControllers.count >
                NSPageControllerMaximumCachedControllersPerIdentifier) {
                [cachedControllers removeObjectAtIndex:0];
            }
        }
        if (cachedControllers.count == 0)
            [_reuseQueue removeObjectForKey:_currentIdentifier];
    }
    NSView *oldView = _selectedViewController.viewIfLoaded;
    if (oldView.superview == _contentView)
        [oldView removeFromSuperview];
    _selectedViewController = controller;
    if (_selectedViewController != nil && _contentView != nil) {
        NSView *selectedView = _selectedViewController.view;
        id object = _selectedIndex >= 0 &&
            (unsigned long long)_selectedIndex < _arrangedObjects.count
                ? _arrangedObjects[(NSUInteger)_selectedIndex] : nil;
        selectedView.frame = [self _frameForRepresentedObject:object
            defaultFrame:_contentView.bounds];
        [_contentView addSubview:selectedView];
    }
}

- (NSView *)contentView { return _contentView; }

- (void)setContentView:(NSView *)view
{
    if (_contentView == view)
        return;
    NSView *selected = _selectedViewController.viewIfLoaded;
    if (selected.superview == _contentView)
        [selected removeFromSuperview];
    _contentView = view;
    if (selected != nil && view != nil) {
        selected.frame = [self _frameForRepresentedObject:
            (_selectedIndex >= 0 &&
                (unsigned long long)_selectedIndex < _arrangedObjects.count
                    ? _arrangedObjects[(NSUInteger)_selectedIndex] : nil)
            defaultFrame:view.bounds];
        [view addSubview:selected];
    }
}

- (NSString *)currentIdentifier { return _currentIdentifier; }
- (void)setCurrentIdentifier:(NSString *)identifier
{
    if (_currentIdentifier == identifier || [_currentIdentifier isEqual:identifier])
        return;
    _currentIdentifier = [identifier copy];
}
- (id<NSPageControllerDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSPageControllerDelegate>)delegate
{
    _delegate = delegate;
    _pcDelegateFlags.delegateRespondsToIdentifierForRepresentedObject =
        [(id)delegate respondsToSelector:
            @selector(pageController:identifierForRepresentedObject:)];
    _pcDelegateFlags.delegateRespondsToViewControllerForIdentifier =
        [(id)delegate respondsToSelector:
            @selector(pageController:viewControllerForIdentifier:)];
    _pcDelegateFlags.delegateRespondsToPrepareView =
        [(id)delegate respondsToSelector:
            @selector(pageController:prepareViewController:withObject:)];
    _pcDelegateFlags.delegateRespondsToDidTransition =
        [(id)delegate respondsToSelector:
            @selector(pageController:didTransitionToObject:)];
    _pcDelegateFlags.delegateRespondsToFrameForRepresentedObject =
        [(id)delegate respondsToSelector:
            @selector(pageController:frameForRepresentedObject:)];
    _pcDelegateFlags.delegateRespondsToWillLiveTransition =
        [(id)delegate respondsToSelector:
            @selector(pageController:willLiveTransitionToObject:direction:)];
    _pcDelegateFlags.delegateRespondsToDidLiveTransition =
        [(id)delegate respondsToSelector:
            @selector(pageController:didLiveTransitionToObject:direction:)];
}
- (long long)transitionStyle { return _transitionStyle; }
- (void)setTransitionStyle:(long long)value { _transitionStyle = value; }
- (NSDictionary *)animations { return _animationsDictionary; }
- (void)setAnimations:(NSDictionary *)value
{
    if (_animationsDictionary == value)
        return;
    _animationsDictionary = [value copy];
}

- (void)navigateBack:(id)sender
{
    (void)sender;
    if (_selectedIndex > 0)
        [self _navigateToIndex:_selectedIndex - 1 animated:1];
}

- (void)navigateForward:(id)sender
{
    (void)sender;
    if (NSPageControllerHasForwardObject(_selectedIndex,
        _arrangedObjects.count))
        [self _navigateToIndex:_selectedIndex + 1 animated:1];
}

- (void)navigateForwardToObject:(id)object
{
    if (object == nil)
        return;
    NSUInteger index = [_arrangedObjects indexOfObject:object];
    if (index == NSNotFound) {
        [self removeForwardNavigableObjects];
        [_arrangedObjects addObject:object];
        index = _arrangedObjects.count - 1;
    }
    [self _navigateToIndex:(long long)index animated:1];
}

- (void)removeForwardNavigableObjects
{
    if (_selectedIndex < 0)
        return;
    NSUInteger retainedCount = (NSUInteger)_selectedIndex + 1;
    while (_arrangedObjects.count > retainedCount)
        [_arrangedObjects removeLastObject];
    NSPageControllerEnsureSnapshotSlots(_snapshots, retainedCount);
    NSMutableDictionary *order = NSPageControllerSnapshotAccessOrder(self, NO);
    for (NSNumber *key in [order.allKeys copy]) {
        if (key.unsignedLongLongValue >= retainedCount)
            [order removeObjectForKey:key];
    }
}

- (void)takeSelectedIndexFrom:(id)sender
{
    if ([sender respondsToSelector:@selector(selectedIndex)])
        self.selectedIndex = (long long)[sender selectedIndex];
}

- (BOOL)validateUserInterfaceItem:(id)item
{
    SEL action = [item respondsToSelector:@selector(action)]
        ? [(id<PearsUserInterfaceActionItem>)item action] : NULL;
    if (action == @selector(navigateBack:))
        return _selectedIndex > 0;
    if (action == @selector(navigateForward:))
        return NSPageControllerHasForwardObject(_selectedIndex,
            _arrangedObjects.count);
    return YES;
}

- (void)completeTransition
{
    NSPageControllerTransitionState *state =
        objc_getAssociatedObject(self, NSPageControllerTransitionStateKey);
    if (state.active && state.live &&
        _pcDelegateFlags.delegateRespondsToDidLiveTransition)
        [_delegate pageController:self didLiveTransitionToObject:
            state.destinationObject direction:state.direction];
    state.active = NO;
    [state.timer invalidate];
    state.timer = nil;
    state.live = NO;
    state.progress = 1.0;
    state.sourceController = nil;
    state.destinationController = nil;
    state.destinationObject = nil;
    state.sourceImageView = nil;
    state.destinationImageView = nil;
    state.accumulatedDelta = 0;
    _pcFlags.inSwipeGesture = 0;
    [self hideTransitionView];
    if (_selectedViewController != nil && _contentView != nil) {
        NSView *selected = _selectedViewController.viewIfLoaded;
        if (selected != nil && selected.superview != _contentView) {
            selected.frame = [self _frameForRepresentedObject:
                (_selectedIndex >= 0 &&
                    (unsigned long long)_selectedIndex < _arrangedObjects.count
                    ? _arrangedObjects[(NSUInteger)_selectedIndex] : nil)
                defaultFrame:_contentView.bounds];
            [_contentView addSubview:selected];
        }
    }
}
- (BOOL)wantsScrollEventsForSwipeTrackingOnAxis:(long long)axis
{
    return (axis == 0 || axis == 1) && _arrangedObjects.count > 1;
}
- (void)scrollWheel:(id)event
{
    NSPageControllerTransitionState *state =
        objc_getAssociatedObject(self, NSPageControllerTransitionStateKey);
    double dx = [event scrollingDeltaX];
    double dy = [event scrollingDeltaY];
    double delta = fabs(dx) >= fabs(dy) ? dx : dy;
    NSEventPhase phase = [event phase];
    NSEventPhase momentum = [event momentumPhase];
    BOOL began = ((phase | momentum) & NSEventPhaseBegan) != 0;
    BOOL ended = ((phase | momentum) &
        (NSEventPhaseEnded | NSEventPhaseCancelled)) != 0;
    if (began) {
        if (state.active)
            [self completeTransition];
        state.sourceController = _selectedViewController;
        state.sourceIndex = _selectedIndex;
        state.destinationController = nil;
        state.destinationObject = nil;
        state.destinationIndex = -1;
        state.direction = 0;
        state.accumulatedDelta = 0;
        state.active = YES;
        state.live = YES;
        _pcFlags.inSwipeGesture = 1;
    }
    if (!state.active || _selectedIndex < 0) {
        if (ended)
            [self completeTransition];
        return;
    }
    state.accumulatedDelta += delta;
    if (state.accumulatedDelta > 0)
        state.direction = -1;
    else if (state.accumulatedDelta < 0)
        state.direction = 1;
    long long target = _selectedIndex;
    if (state.direction > 0 && target < LLONG_MAX)
        target++;
    else if (state.direction < 0 && target > LLONG_MIN)
        target--;
    if (state.direction != 0 && target >= 0 &&
        (unsigned long long)target < _arrangedObjects.count &&
        state.destinationIndex != target) {
        state.destinationIndex = target;
        state.destinationObject = _arrangedObjects[(NSUInteger)target];
        if (_pcDelegateFlags.delegateRespondsToWillLiveTransition)
            [_delegate pageController:self willLiveTransitionToObject:
                state.destinationObject direction:state.direction];
    }
    if (ended) {
        if (state.destinationIndex >= 0 &&
            state.destinationIndex != _selectedIndex)
            [self _navigateToIndex:state.destinationIndex animated:1];
        [self completeTransition];
    }
}
- (BOOL)dontCacheViewControllers { return _pcFlags.private1 != 0; }
- (void)setDontCacheViewControllers:(BOOL)value
{
    _pcFlags.private1 = value != NO;
    if (value)
        [_reuseQueue removeAllObjects];
}
- (void)hideTransitionView
{
    [_transitionView removeFromSuperview];
    _transitionView = nil;
}
- (id)animator { return self; }
- (id)animationForKey:(NSString *)key { return _animationsDictionary[key]; }
+ (id)defaultAnimationForKey:(NSString *)key { (void)key; return nil; }
+ (void)_performWithoutAnimation:(void (^)(void))animation
{
    if (animation != nil)
        animation();
}

- (void)_animateView:(NSView *)source frame:(NSRect)sourceFrame
               toView:(NSView *)destination frame:(NSRect)destinationFrame
           direction:(long long)direction
{
    if (_contentView == nil || source == nil || destination == nil)
        return;
    NSPageControllerTransitionState *state =
        objc_getAssociatedObject(self, NSPageControllerTransitionStateKey);
    if (state == nil)
        return;
    // Capture both rendered view trees before removing/reparenting either page.
    SEL snapshotSelector = sel_registerName("_cgSnapshotOfView:");
    id sourceImage = [self respondsToSelector:snapshotSelector]
        ? ((id (*)(id, SEL, id))objc_msgSend)(self, snapshotSelector, source) : nil;
    id destinationImage = [self respondsToSelector:snapshotSelector]
        ? ((id (*)(id, SEL, id))objc_msgSend)(self, snapshotSelector, destination) : nil;
    if (sourceImage == nil && state.sourceIndex >= 0)
        sourceImage = [self _cachedSnapshotForIndex:(NSUInteger)state.sourceIndex];
    if (destinationImage == nil && state.destinationIndex >= 0)
        destinationImage = [self _cachedSnapshotForIndex:
            (NSUInteger)state.destinationIndex];
    if (sourceImage != nil && state.sourceIndex >= 0)
        [self _cacheSnapshot:sourceImage forIndex:(NSUInteger)state.sourceIndex];
    if (destinationImage != nil && state.destinationIndex >= 0)
        [self _cacheSnapshot:destinationImage
            forIndex:(NSUInteger)state.destinationIndex];
    Class imageViewClass = objc_getClass("_NSPageControllerImageView");
    SEL imageSetter = sel_registerName("setImage:");
    NSView *overlay = [[NSView alloc] initWithFrame:_contentView.bounds];
    NSView *from = [[NSView alloc] initWithFrame:sourceFrame];
    NSView *to = [[NSView alloc] initWithFrame:destinationFrame];
    if (imageViewClass != Nil && sourceImage != nil && destinationImage != nil) {
        from = [[imageViewClass alloc] initWithFrame:sourceFrame];
        to = [[imageViewClass alloc] initWithFrame:destinationFrame];
        if ([from respondsToSelector:imageSetter])
            ((void (*)(id, SEL, id))objc_msgSend)(from, imageSetter, sourceImage);
        if ([to respondsToSelector:imageSetter])
            ((void (*)(id, SEL, id))objc_msgSend)(to, imageSetter, destinationImage);
    } else {
        // Fallback preserves actual content on implementations without Tahoe's
        // private snapshot hooks, though it is not an immutable pixel capture.
        [from addSubview:source];
        [to addSubview:destination];
    }
    [overlay addSubview:from];
    [overlay addSubview:to];
    [_contentView addSubview:overlay];
    _transitionView = overlay;
    state.progress = 0.0;
    state.sourceImageView = from;
    state.destinationImageView = to;
    state.sourceFrame = sourceFrame;
    state.destinationFrame = destinationFrame;
    // Honor the documented animation dictionary's duration when supplied;
    // unsupported animation objects keep the conservative portable default.
    id configuredDuration = _animationsDictionary[@"duration"];
    double duration = [configuredDuration respondsToSelector:@selector(doubleValue)]
        ? [configuredDuration doubleValue] : 0.25;
    state.duration = isfinite(duration) && duration > 0.0
        ? fmin(duration, 10.0) : 0.25;
    state.startTime = [NSDate timeIntervalSinceReferenceDate];
    double width = _contentView.bounds.size.width;
    double offset = width * (direction < 0 ? -1.0 : 1.0);
    NSRect fromTarget = sourceFrame;
    NSRect toTarget = destinationFrame;
    fromTarget.origin.x -= offset;
    toTarget.origin.x += offset;
    to.frame = toTarget;
    from.frame = sourceFrame;
    state.sourceFrame = fromTarget;
    state.destinationFrame = destinationFrame;
    state.timer = [NSTimer timerWithTimeInterval:1.0 / 60.0 repeats:YES
        block:^(NSTimer *timer) {
            (void)timer;
            NSPageControllerTransitionState *current =
                objc_getAssociatedObject(self, NSPageControllerTransitionStateKey);
            if (!current.active || current.sourceImageView == nil ||
                current.destinationImageView == nil) {
                [self completeTransition];
                return;
            }
            NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
            current.progress = fmin(1.0, fmax(0.0,
                (now - current.startTime) / current.duration));
            double eased = NSPageControllerEaseProgress(
                self->_animationsDictionary[@"timingFunction"],
                current.progress);
            NSRect fromFrame = sourceFrame;
            fromFrame.origin.x += (current.sourceFrame.origin.x -
                sourceFrame.origin.x) * eased;
            NSRect toFrame = toTarget;
            toFrame.origin.x += (destinationFrame.origin.x -
                toTarget.origin.x) * eased;
            current.sourceImageView.frame = fromFrame;
            current.destinationImageView.frame = toFrame;
            if (current.progress >= 1.0)
                [self completeTransition];
        }];
    Class runLoopClass = objc_getClass("NSRunLoop");
    SEL currentRunLoop = sel_registerName("currentRunLoop");
    SEL addTimer = sel_registerName("addTimer:forMode:");
    if (runLoopClass != Nil && [runLoopClass respondsToSelector:currentRunLoop]) {
        id runLoop = ((id (*)(id, SEL))objc_msgSend)((id)runLoopClass, currentRunLoop);
        ((void (*)(id, SEL, id, id))objc_msgSend)(runLoop, addTimer,
            state.timer, @"NSRunLoopCommonModes");
    }
}
@end
