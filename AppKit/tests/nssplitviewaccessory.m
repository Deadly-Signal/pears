// SPDX-License-Identifier: MIT
// Focused checks for accessory controller view and hidden state.
#import <AppKit/NSSplitViewItemAccessoryViewController.h>

int main(void)
{
    NSSplitViewItemAccessoryViewController *controller =
        [[NSSplitViewItemAccessoryViewController alloc] init];
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 80.0, 20.0)];
    controller.view = view;
    controller.hidden = YES;
    controller.automaticallyAppliesContentInsets = YES;
    if (controller.documentView != view || !controller.isHidden ||
        !controller.automaticallyAppliesContentInsets)
        return 1;
    controller.hidden = NO;
    if (controller.isHidden)
        return 2;
    return 0;
}
