// SPDX-License-Identifier: MIT
// Link fixture for NSViewController's selected Tahoe API surface.
#import <AppKit/NSViewController.h>

@interface LazyViewController : NSViewController {
    NSUInteger _loadCount;
}
@property (nonatomic, readonly) NSUInteger loadCount;
@end

@implementation LazyViewController
- (void)loadView
{
    ++_loadCount;
    self.view = [[NSView alloc] initWithFrame:NSZeroRect];
}
- (NSUInteger)loadCount { return _loadCount; }
@end

int main(void)
{
    NSViewController *controller =
        [[NSViewController alloc] initWithNibName:nil bundle:nil];
    if (controller == nil || controller.nibName != nil ||
        controller.nibBundle != nil || controller.isViewLoaded ||
        controller.viewIfLoaded != nil)
        return 1;

    LazyViewController *lazy = [[LazyViewController alloc] init];
    if (lazy.viewIfLoaded != nil || lazy.loadCount != 0)
        return 2;
    [lazy loadViewIfNeeded];
    NSView *lazyView = lazy.viewIfLoaded;
    if (lazyView == nil || !lazy.isViewLoaded || lazy.loadCount != 1 ||
        lazy.view != lazyView || lazy.loadCount != 1)
        return 3;
    lazy.view = nil;
    if (lazy.isViewLoaded || lazy.viewIfLoaded != nil)
        return 4;
    if (lazy.view == nil || lazy.loadCount != 2)
        return 5;

    NSObject *representedObject = [[NSObject alloc] init];
    controller.representedObject = representedObject;
    controller.title = @"Desktop";
    if (controller.representedObject != representedObject ||
        ![controller.title isEqualToString:@"Desktop"])
        return 6;

    NSView *loadedView = controller.view;
    if (loadedView == nil || !controller.isViewLoaded ||
        controller.viewIfLoaded != loadedView)
        return 7;

    NSView *replacement = [[NSView alloc] initWithFrame:NSZeroRect];
    controller.view = replacement;
    return controller.viewIfLoaded == replacement ? 0 : 8;
}
