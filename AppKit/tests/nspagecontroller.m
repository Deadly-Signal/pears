// SPDX-License-Identifier: MIT
#import <AppKit/NSPageController.h>

int main(void)
{
    NSPageController *pages = [[NSPageController alloc] init];
    NSArray *objects = [NSArray arrayWithObjects:@"first", @"second",
        @"third", nil];
    pages.arrangedObjects = objects;
    if (pages.arrangedObjects.count != 3 || pages.selectedIndex != 0)
        return 1;
    [pages navigateForward:nil];
    if (pages.selectedIndex != 1 || pages.selectedViewController == nil)
        return 2;
    [pages navigateForward:nil];
    [pages navigateForward:nil];
    if (pages.selectedIndex != 2)
        return 3;
    [pages navigateBack:nil];
    if (pages.selectedIndex != 1)
        return 4;
    [pages removeForwardNavigableObjects];
    if (pages.arrangedObjects.count != 2)
        return 5;
    pages.selectedIndex = 100;
    if (pages.selectedIndex != 1)
        return 6;
    return 0;
}
