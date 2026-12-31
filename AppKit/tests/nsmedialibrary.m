// SPDX-License-Identifier: MIT
#import <AppKit/NSMediaLibraryBrowserController.h>

int main(void)
{
    NSMediaLibraryBrowserController *controller =
        [NSMediaLibraryBrowserController sharedMediaLibraryBrowserController];
    controller.frame = NSMakeRect(1, 2, 300, 200);
    controller.mediaLibraries = 3;
    controller.visible = YES;
    if (!controller.isVisible || controller.mediaLibraries != 3)
        return 1;
    if (controller.frame.size.width != 300)
        return 2;
    [controller togglePanel:nil];
    return controller.isVisible ? 3 : 0;
}
