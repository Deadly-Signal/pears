// SPDX-License-Identifier: MIT
#import <AppKit/NSTitlebarAccessoryViewController.h>
#import <AppKit/NSTitlebarSeparatorView.h>
#import <AppKit/NSTitlebarView.h>

int main(void)
{
    NSTitlebarAccessoryViewController *accessory = [NSTitlebarAccessoryViewController new];
    accessory.layoutAttribute = NSLayoutAttributeTop;
    accessory.fullScreenMinHeight = 24.0;
    accessory.hidden = YES;
    if (accessory.layoutAttribute != NSLayoutAttributeTop || !accessory.isHidden)
        return 1;

    NSTitlebarSeparatorView *separator =
        [[NSTitlebarSeparatorView alloc] initWithFrame:NSMakeRect(0, 0, 100, 1)];
    separator.type = 2;
    if (separator.type != 2 || !separator.ignoreHitTest)
        return 2;

    NSTitlebarView *titlebar = [[NSTitlebarView alloc] initWithFrame:NSZeroRect];
    titlebar.transparent = YES;
    return titlebar.isTransparent ? 0 : 3;
}
