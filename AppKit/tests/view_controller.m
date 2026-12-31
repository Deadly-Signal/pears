// SPDX-License-Identifier: MIT
// Link fixture for NSViewController's selected Tahoe API surface.
#import <AppKit/NSViewController.h>
#import <Foundation/NSArray.h>

@interface LazyViewController : NSViewController {
    NSUInteger _loadCount;
    NSUInteger _didLoadCount;
}
@property (nonatomic, readonly) NSUInteger loadCount;
@property (nonatomic, readonly) NSUInteger didLoadCount;
@end

@implementation LazyViewController
- (void)loadView
{
    ++_loadCount;
    self.view = [[NSView alloc] initWithFrame:NSZeroRect];
}
- (NSUInteger)loadCount { return _loadCount; }
- (void)viewDidLoad { ++_didLoadCount; }
- (NSUInteger)didLoadCount { return _didLoadCount; }
@end

@interface LifecycleViewController : NSViewController {
    NSUInteger _willMoveCount;
    NSUInteger _didMoveCount;
    BOOL _lastWillMoveWasRemoval;
    BOOL _lastDidMoveWasRemoval;
}
@property (nonatomic, readonly) NSUInteger willMoveCount;
@property (nonatomic, readonly) NSUInteger didMoveCount;
@property (nonatomic, readonly) BOOL lastWillMoveWasRemoval;
@property (nonatomic, readonly) BOOL lastDidMoveWasRemoval;
@end

@interface SizeObservingViewController : NSViewController {
    NSUInteger _sizeChangeCount;
    NSViewController *_lastChangedController;
    NSUInteger _presentedSizeChangeCount;
}
@property (nonatomic, readonly) NSUInteger sizeChangeCount;
@property (nonatomic, readonly) NSViewController *lastChangedController;
@property (nonatomic, readonly) NSUInteger presentedSizeChangeCount;
@end

@interface AppearanceViewController : NSViewController {
    NSUInteger _appearanceCount;
    NSUInteger _disappearanceCount;
}
@property (nonatomic, readonly) NSUInteger appearanceCount;
@property (nonatomic, readonly) NSUInteger disappearanceCount;
- (void)viewWillAppear;
- (void)viewWillDisappear;
@end

@implementation AppearanceViewController
- (void)viewWillAppear { ++_appearanceCount; }
- (void)viewWillDisappear { ++_disappearanceCount; }
- (NSUInteger)appearanceCount { return _appearanceCount; }
- (NSUInteger)disappearanceCount { return _disappearanceCount; }
@end

@implementation SizeObservingViewController
- (void)presentedViewControllerDidChangePreferredContentSize:(NSViewController *)controller
{
    (void)controller;
    ++_presentedSizeChangeCount;
}
- (NSUInteger)presentedSizeChangeCount { return _presentedSizeChangeCount; }
- (void)preferredContentSizeDidChangeForViewController:(NSViewController *)controller
{
    ++_sizeChangeCount;
    _lastChangedController = controller;
}
- (NSUInteger)sizeChangeCount { return _sizeChangeCount; }
- (NSViewController *)lastChangedController { return _lastChangedController; }
@end

@implementation LifecycleViewController
- (void)willMoveToParentViewController:(NSViewController *)parent
{
    ++_willMoveCount;
    _lastWillMoveWasRemoval = parent == nil;
}
- (void)didMoveToParentViewController:(NSViewController *)parent
{
    ++_didMoveCount;
    _lastDidMoveWasRemoval = parent == nil;
}
- (NSUInteger)willMoveCount { return _willMoveCount; }
- (NSUInteger)didMoveCount { return _didMoveCount; }
- (BOOL)lastWillMoveWasRemoval { return _lastWillMoveWasRemoval; }
- (BOOL)lastDidMoveWasRemoval { return _lastDidMoveWasRemoval; }
@end

int main(void)
{
    AppearanceViewController *appearing = [[AppearanceViewController alloc] init];
    [appearing beginAppearanceTransition:YES];
    if (appearing.appearanceCount != 1)
        return 1;
    [appearing endAppearanceTransition];
    [appearing endAppearanceTransition];
    [appearing beginAppearanceTransition:NO];
    if (appearing.disappearanceCount != 1)
        return 31;
    [appearing endAppearanceTransition];

    NSViewController *controller =
        [[NSViewController alloc] initWithNibName:nil bundle:nil];
    if (controller == nil || controller.nibName != nil ||
        controller.nibBundle != nil || controller.isViewLoaded ||
        controller.viewIfLoaded != nil)
        return 1;

    LazyViewController *lazy = [[LazyViewController alloc] init];
    if (lazy.viewIfLoaded != nil || lazy.loadCount != 0 ||
        lazy.didLoadCount != 0)
        return 2;
    [lazy loadViewIfNeeded];
    NSView *lazyView = lazy.viewIfLoaded;
    if (lazyView == nil || !lazy.isViewLoaded || lazy.loadCount != 1 ||
        lazy.didLoadCount != 1 || lazy.view != lazyView ||
        lazy.loadCount != 1 || lazy.didLoadCount != 1)
        return 3;
    lazy.view = nil;
    if (lazy.isViewLoaded || lazy.viewIfLoaded != nil)
        return 4;
    if (lazy.view == nil || lazy.loadCount != 2 || lazy.didLoadCount != 1)
        return 5;

    NSObject *representedObject = [[NSObject alloc] init];
    controller.representedObject = representedObject;
    controller.title = @"Desktop";
    if (controller.representedObject != representedObject ||
        ![controller.title isEqualToString:@"Desktop"])
        return 6;

    SizeObservingViewController *sizeParent =
        [[SizeObservingViewController alloc] init];
    NSViewController *sizeChild = [[NSViewController alloc] init];
    [sizeParent addChildViewController:sizeChild];
    sizeChild.preferredContentSize = NSMakeSize(320.0, 240.0);
    if (!NSEqualSizes(sizeChild.preferredContentSize, NSMakeSize(320.0, 240.0)) ||
        sizeParent.sizeChangeCount != 1 ||
        sizeParent.lastChangedController != sizeChild)
        return 17;
    sizeChild.preferredContentSize = NSMakeSize(320.0, 240.0);
    if (sizeParent.sizeChangeCount != 1)
        return 18;
    sizeChild.preferredContentSize = NSZeroSize;
    if (sizeParent.sizeChangeCount != 2)
        return 19;
    NSViewController *presentedChild = [[NSViewController alloc] init];
    [sizeParent presentViewController:presentedChild animator:nil];
    if (presentedChild.presentingViewController != sizeParent ||
        sizeParent.presentedViewControllers.count != 1)
        return 25;
    // Reject both a direct reciprocal presentation and a longer cycle without
    // disturbing the valid presentation that was already established.
    [presentedChild presentViewController:sizeParent animator:nil];
    if (presentedChild.presentedViewControllers.count != 0 ||
        sizeParent.presentingViewController != nil ||
        presentedChild.presentingViewController != sizeParent ||
        sizeParent.presentedViewControllers.count != 1)
        return 28;
    NSViewController *nestedPresenter = [[NSViewController alloc] init];
    [presentedChild presentViewController:nestedPresenter animator:nil];
    [nestedPresenter presentViewController:sizeParent animator:nil];
    if (nestedPresenter.presentedViewControllers.count != 0 ||
        nestedPresenter.presentingViewController != presentedChild ||
        presentedChild.presentedViewControllers.count != 1)
        return 29;
    presentedChild.preferredContentSize = NSMakeSize(400.0, 300.0);
    if (sizeParent.presentedSizeChangeCount != 1 ||
        sizeParent.sizeChangeCount != 2)
        return 26;
    [sizeParent dismissViewController:presentedChild];
    if (presentedChild.presentingViewController != nil ||
        sizeParent.presentedViewControllers.count != 0)
        return 27;
    [presentedChild dismissViewController:nestedPresenter];
    if (nestedPresenter.presentingViewController != nil ||
        presentedChild.presentedViewControllers.count != 0)
        return 30;

    NSView *loadedView = controller.view;
    if (loadedView == nil || !controller.isViewLoaded ||
        controller.viewIfLoaded != loadedView)
        return 7;

    NSView *replacement = [[NSView alloc] initWithFrame:NSZeroRect];
    controller.view = replacement;
    if (controller.viewIfLoaded != replacement)
        return 8;

    NSViewController *parent = [[NSViewController alloc] init];
    NSViewController *newParent = [[NSViewController alloc] init];
    LifecycleViewController *child = [[LifecycleViewController alloc] init];
    if (parent.parentViewController != nil || parent.childViewControllers.count != 0)
        return 9;
    [parent addChildViewController:child];
    if (child.parentViewController != parent ||
        parent.childViewControllers.count != 1 ||
        [parent.childViewControllers objectAtIndex:0] != child ||
        child.willMoveCount != 1 || child.didMoveCount != 1)
        return 10;
    NSViewController *earlierChild = [[NSViewController alloc] init];
    [parent insertChildViewController:earlierChild atIndex:0];
    if (parent.childViewControllers.count != 2 ||
        [parent.childViewControllers objectAtIndex:0] != earlierChild ||
        [parent.childViewControllers objectAtIndex:1] != child ||
        earlierChild.parentViewController != parent)
        return 20;
    [parent moveChildViewControllerAtIndex:0 toIndex:1];
    if ([parent.childViewControllers objectAtIndex:0] != earlierChild ||
        [parent.childViewControllers objectAtIndex:1] != child)
        return 21;
    [parent moveChildViewControllerAtIndex:1 toIndex:0];
    if ([parent.childViewControllers objectAtIndex:0] != child)
        return 24;
    [parent moveChildViewControllerAtIndex:-1 toIndex:0];
    [parent moveChildViewControllerAtIndex:0 toIndex:2];
    if ([parent.childViewControllers objectAtIndex:0] != child)
        return 22;
    [parent addChildViewController:child];
    [parent addChildViewController:parent];
    if (parent.childViewControllers.count != 2 || child.willMoveCount != 1)
        return 11;
    [parent removeChildViewControllerAtIndex:0];
    if (child.parentViewController != nil ||
        [parent.childViewControllers objectAtIndex:0] != earlierChild)
        return 23;

    LifecycleViewController *grandchild = [[LifecycleViewController alloc] init];
    [child addChildViewController:grandchild];
    [grandchild addChildViewController:parent];
    if (grandchild.parentViewController != child || parent.parentViewController != nil)
        return 12;
    [child removeChildViewControllerAtIndex:0];
    if (grandchild.parentViewController != nil ||
        child.childViewControllers.count != 0 ||
        !grandchild.lastWillMoveWasRemoval || !grandchild.lastDidMoveWasRemoval)
        return 13;

    [newParent addChildViewController:child];
    if (child.parentViewController != newParent ||
        parent.childViewControllers.count != 0 ||
        newParent.childViewControllers.count != 1 || child.willMoveCount != 3 ||
        child.didMoveCount != 3 || child.lastWillMoveWasRemoval ||
        child.lastDidMoveWasRemoval)
        return 14;
    [child removeFromParentViewController];
    [child removeFromParentViewController];
    if (child.parentViewController != nil || newParent.childViewControllers.count != 0 ||
        child.willMoveCount != 4 || child.didMoveCount != 4 ||
        !child.lastWillMoveWasRemoval || !child.lastDidMoveWasRemoval)
        return 15;
    [parent removeChildViewControllerAtIndex:-1];
    return parent.childViewControllers.count == 1 ? 0 : 16;
}
