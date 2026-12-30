// SPDX-License-Identifier: MIT
#import <AppKit/NSPageController.h>
#import <Foundation/NSNumber.h>
#import <limits.h>

@interface NSPageController (PageControllerAnimatorTesting)
- (void)_navigateToIndex:(long long)index animated:(signed char)animated;
- (id)_cachedSnapshotForIndex:(NSUInteger)index;
- (void)_cacheSnapshot:(id)snapshot forIndex:(NSUInteger)index;
@end

@interface PageControllerDelegate : NSObject <NSPageControllerDelegate> {
@public
    NSUInteger prepared;
    NSUInteger transitioned;
    NSUInteger willSelect;
    NSUInteger didSelect;
    BOOL replaceModelDuringWillSelect;
    BOOL returnControllerWithoutView;
    NSRect requestedFrame;
    id lastObject;
    NSViewController *lastController;
}
@end

@interface PageControllerActionItem : NSObject {
    SEL _action;
}
- (instancetype)initWithAction:(SEL)action;
- (SEL)action;
@end

@implementation PageControllerActionItem
- (instancetype)initWithAction:(SEL)action
{
    self = [super init];
    if (self)
        _action = action;
    return self;
}
- (SEL)action { return _action; }
@end

@implementation PageControllerDelegate
- (void)pageController:(id)controller willSelectObject:(id)object
{
    (void)object;
    willSelect++;
    if (replaceModelDuringWillSelect) {
        replaceModelDuringWillSelect = NO;
        [(NSPageController *)controller setArrangedObjects:@[@"replacement"]];
    }
}
- (void)pageController:(id)controller didSelectObject:(id)object
{
    (void)controller;
    (void)object;
    didSelect++;
}
- (NSString *)pageController:(id)controller
    identifierForRepresentedObject:(id)object
{
    (void)controller;
    return [object description];
}
- (NSRect)pageController:(id)controller frameForRepresentedObject:(id)object
{
    (void)controller;
    (void)object;
    return requestedFrame;
}
- (NSViewController *)pageController:(id)controller
    viewControllerForIdentifier:(NSString *)identifier
{
    (void)controller;
    (void)identifier;
    lastController = [[NSViewController alloc] init];
    if (returnControllerWithoutView)
        return lastController;
    (void)lastController.view;
    return lastController;
}
- (void)pageController:(id)controller prepareViewController:
    (NSViewController *)viewController withObject:(id)object
{
    (void)controller;
    (void)viewController;
    prepared++;
    lastObject = object;
}
- (void)pageController:(id)controller didTransitionToObject:(id)object
{
    (void)controller;
    transitioned++;
    lastObject = object;
}
@end

int main(void)
{
    NSPageController *pages = [[NSPageController alloc] init];
    PageControllerDelegate *delegate = [[PageControllerDelegate alloc] init];
    delegate->requestedFrame = NSMakeRect(3, 4, 50, 60);
    pages.delegate = delegate;
    NSArray *objects = [NSArray arrayWithObjects:@"first", @"second",
        @"third", nil];
    pages.arrangedObjects = objects;
    if (pages.arrangedObjects.count != 3 || pages.selectedIndex != 0)
        return 1;
    if (![pages.currentIdentifier isEqual:@"first"] ||
        delegate->prepared != 1 || delegate->transitioned != 1 ||
        delegate->willSelect != 1 || delegate->didSelect != 1 ||
        delegate->lastObject != objects[0])
        return 7;
    if (!NSEqualRects(pages.selectedViewController.view.frame,
        delegate->requestedFrame))
        return 25;
    pages.delegate = delegate;
    pages.contentView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 90, 80)];
    if (!NSEqualRects(pages.selectedViewController.view.frame,
        delegate->requestedFrame))
        return 26;
    [pages navigateForward:nil];
    if (pages.selectedIndex != 1 || pages.selectedViewController == nil ||
        ![pages.currentIdentifier isEqual:@"second"] ||
        delegate->prepared != 2 || delegate->transitioned != 2 ||
        delegate->willSelect != 2 || delegate->didSelect != 2)
        return 2;
    [pages navigateForward:nil];
    [pages navigateForward:nil];
    if (pages.selectedIndex != 2)
        return 3;
    [pages navigateBack:nil];
    NSViewController *secondController = pages.selectedViewController;
    if (pages.selectedIndex != 1)
        return 4;
    [pages navigateForward:nil];
    if (pages.selectedIndex != 2)
        return 11;
    [pages navigateBack:nil];
    if (pages.selectedIndex != 1 ||
        pages.selectedViewController != secondController)
        return 12;
    if (pages.selectedViewController.viewIfLoaded == nil)
        return 23;
    pages.arrangedObjects = @[@"first", @"second", @"third", @"fourth",
        @"fifth", @"sixth", @"seventh", @"eighth", @"ninth", @"tenth",
        @"eleventh"];
    if (pages.selectedIndex != 1 ||
        pages.selectedViewController == secondController)
        return 22;
    NSObject *snapshots[10];
    for (NSUInteger index = 0; index < 10; index++) {
        snapshots[index] = [[NSObject alloc] init];
        [pages _cacheSnapshot:snapshots[index] forIndex:index];
    }
    if ([pages _cachedSnapshotForIndex:0] != nil ||
        [pages _cachedSnapshotForIndex:1] != nil ||
        [pages _cachedSnapshotForIndex:2] != snapshots[2] ||
        [pages _cachedSnapshotForIndex:9] != snapshots[9])
        return 27;
    [pages _cachedSnapshotForIndex:2];
    [pages _cacheSnapshot:[[NSObject alloc] init] forIndex:10];
    if ([pages _cachedSnapshotForIndex:2] != snapshots[2] ||
        [pages _cachedSnapshotForIndex:3] != nil ||
        [pages _cachedSnapshotForIndex:10] == nil)
        return 28;
    pages.arrangedObjects = @[@"first", @"second", @"third"];
    if ([pages _cachedSnapshotForIndex:2] != nil)
        return 29;
    [pages _navigateToIndex:0 animated:0];
    if (pages.selectedIndex != 0 ||
        ![pages.currentIdentifier isEqual:@"first"])
        return 17;
    [pages _navigateToIndex:99 animated:1];
    if (pages.selectedIndex != 0)
        return 18;
    [pages setDontCacheViewControllers:YES];
    [pages navigateForward:nil];
    [pages navigateBack:nil];
    if (pages.selectedViewController == secondController)
        return 13;
    [pages removeForwardNavigableObjects];
    if (pages.arrangedObjects.count != 2 || pages.selectedIndex != 1)
        return 5;
    [pages navigateForwardToObject:@"fourth"];
    if (pages.arrangedObjects.count != 3 || pages.selectedIndex != 2 ||
        ![pages.currentIdentifier isEqual:@"fourth"])
        return 8;
    pages.arrangedObjects = @[@"replacement"];
    if (pages.selectedIndex != 0 || pages.arrangedObjects.count != 1 ||
        ![pages.currentIdentifier isEqual:@"replacement"])
        return 9;
    pages.arrangedObjects = @[];
    if (pages.selectedIndex != -1 || pages.selectedViewController != nil ||
        pages.currentIdentifier != nil)
        return 10;
    pages.selectedIndex = 100;
    if (pages.selectedIndex != -1)
        return 6;
    // Invalid sender indices must remain rejected, and forward validation
    // must not rely on overflowing selectedIndex + 1.
    pages.arrangedObjects = @[@"only"];
    [pages takeSelectedIndexFrom:@(LLONG_MAX)];
    if (pages.selectedIndex != 0 ||
        [pages validateUserInterfaceItem:
            [[PageControllerActionItem alloc]
                initWithAction:@selector(navigateForward:)]] != NO)
        return 24;
    pages.arrangedObjects = @[@"stale", @"current"];
    delegate->replaceModelDuringWillSelect = YES;
    pages.selectedIndex = 0;
    if (pages.selectedIndex != 0 ||
        ![pages.arrangedObjects[0] isEqual:@"replacement"] ||
        ![pages.currentIdentifier isEqual:@"replacement"])
        return 14;
    delegate->returnControllerWithoutView = YES;
    pages.arrangedObjects = @[@"view-check"];
    if (pages.selectedViewController == delegate->lastController ||
        pages.selectedViewController.view == nil)
        return 15;
    PageControllerDelegate *replacementDelegate =
        [[PageControllerDelegate alloc] init];
    pages.delegate = nil;
    pages.delegate = replacementDelegate;
    pages.arrangedObjects = @[@"delegate-a", @"delegate-b"];
    [pages navigateForward:nil];
    if (replacementDelegate->prepared != 2 ||
        replacementDelegate->transitioned != 2 ||
        ![pages.currentIdentifier isEqual:@"delegate-b"])
        return 21;
    return 0;
}
