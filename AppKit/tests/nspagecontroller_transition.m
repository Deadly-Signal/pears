// SPDX-License-Identifier: MIT
#import <AppKit/NSPageController.h>
#import <AppKit/NSEvent.h>
#import <limits.h>

@interface NSPageController (TransitionTesting)
- (void)_navigateToIndex:(long long)index animated:(signed char)animated;
@end

@interface PageScrollEvent : NSObject
@property double scrollingDeltaX;
@property double scrollingDeltaY;
@property NSEventPhase phase;
@property NSEventPhase momentumPhase;
@end
@implementation PageScrollEvent
@end

@interface PageTransitionDelegate : NSObject <NSPageControllerDelegate> {
@public
    NSUInteger willLive;
    NSUInteger didLive;
    id lastObject;
    long long direction;
}
@end
@implementation PageTransitionDelegate
- (void)pageController:(id)controller willLiveTransitionToObject:(id)object
    direction:(long long)value
{
    (void)controller;
    willLive++;
    lastObject = object;
    direction = value;
}
- (void)pageController:(id)controller didLiveTransitionToObject:(id)object
    direction:(long long)value
{
    (void)controller;
    didLive++;
    lastObject = object;
    direction = value;
}
@end

int main(void)
{
    NSPageController *pages = [[NSPageController alloc] init];
    PageTransitionDelegate *delegate = [[PageTransitionDelegate alloc] init];
    pages.delegate = delegate;
    pages.arrangedObjects = @[@"one", @"two", @"three"];
    if (![pages wantsScrollEventsForSwipeTrackingOnAxis:0] ||
        ![pages wantsScrollEventsForSwipeTrackingOnAxis:1] ||
        [pages wantsScrollEventsForSwipeTrackingOnAxis:2])
        return 1;
    PageScrollEvent *event = [[PageScrollEvent alloc] init];
    event.phase = NSEventPhaseBegan;
    event.scrollingDeltaX = -8;
    [pages scrollWheel:event];
    if (delegate->willLive != 1 || delegate->direction != 1 ||
        delegate->lastObject != pages.arrangedObjects[1])
        return 2;
    event.phase = NSEventPhaseChanged;
    event.scrollingDeltaX = -5;
    [pages scrollWheel:event];
    if (delegate->willLive != 1 || pages.selectedIndex != 0)
        return 3;
    event.phase = NSEventPhaseEnded;
    event.scrollingDeltaX = 0;
    [pages scrollWheel:event];
    if (pages.selectedIndex != 1 || delegate->didLive != 1 ||
        delegate->lastObject != pages.arrangedObjects[1])
        return 4;
    [pages _navigateToIndex:2 animated:0];
    if (pages.selectedIndex != 2)
        return 5;
    [pages navigateBack:nil];
    if (pages.selectedIndex != 1)
        return 7;
    [pages navigateForward:nil];
    if (pages.selectedIndex != 2)
        return 8;
    [pages _navigateToIndex:LLONG_MAX animated:1];
    if (pages.selectedIndex != 2)
        return 6;
    return 0;
}
