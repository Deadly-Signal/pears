// SPDX-License-Identifier: MIT
#import <AppKit/NSViewController.h>
#import <AppKit/NSResponder.h>
#import <Foundation/NSArray.h>

@interface BatchController : NSViewController {
    NSUInteger _willAppear;
    NSUInteger _didAppear;
}
@property (nonatomic, readonly) NSUInteger willAppearCount;
@property (nonatomic, readonly) NSUInteger didAppearCount;
@end

@implementation BatchController
- (void)viewWillAppear { ++_willAppear; }
- (void)viewDidAppear { ++_didAppear; }
- (NSUInteger)willAppearCount { return _willAppear; }
- (NSUInteger)didAppearCount { return _didAppear; }
@end

int main(void)
{
    BatchController *parent = [BatchController new];
    NSViewController *first = [NSViewController new];
    NSViewController *second = [NSViewController new];
    [parent addChildViewController:first];
    [parent insertChildViewController:second atIndex:0];
    if (parent.childViewControllers.count != 2 ||
        parent.childViewControllers[0] != second ||
        second.parentViewController != parent)
        return 1;
    [parent moveChildViewControllerAtIndex:0 toIndex:1];
    if (parent.childViewControllers[0] != first ||
        parent.childViewControllers[1] != second)
        return 5;
    [parent moveChildViewControllerAtIndex:1 toIndex:0];
    if (parent.childViewControllers[0] != second ||
        parent.childViewControllers[1] != first)
        return 6;

    [parent beginAppearanceTransition:YES];
    [parent endAppearanceTransition];
    if (parent.willAppearCount != 1 || parent.didAppearCount != 1)
        return 2;

    NSViewController *presented = [NSViewController new];
    [parent presentViewController:presented animator:nil];
    if (presented.presentingViewController != parent ||
        parent.presentedViewControllers.count != 1)
        return 3;
    [presented dismissViewController:nil];
    if (presented.presentingViewController != nil ||
        parent.presentedViewControllers.count != 0)
        return 4;
    return 0;
}
