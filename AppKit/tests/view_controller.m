// SPDX-License-Identifier: MIT
// Link fixture for NSViewController's selected Tahoe API surface.
#import <AppKit/NSViewController.h>

int main(void)
{
    NSViewController *controller =
        [[NSViewController alloc] initWithNibName:nil bundle:nil];
    if (controller == nil || controller.nibName != nil ||
        controller.nibBundle != nil || controller.isViewLoaded ||
        controller.viewIfLoaded != nil)
        return 1;

    NSObject *representedObject = [[NSObject alloc] init];
    controller.representedObject = representedObject;
    controller.title = @"Desktop";
    if (controller.representedObject != representedObject ||
        ![controller.title isEqualToString:@"Desktop"])
        return 2;

    NSView *loadedView = controller.view;
    if (loadedView == nil || !controller.isViewLoaded ||
        controller.viewIfLoaded != loadedView)
        return 3;

    NSView *replacement = [[NSView alloc] initWithFrame:NSZeroRect];
    controller.view = replacement;
    return controller.viewIfLoaded == replacement ? 0 : 4;
}
