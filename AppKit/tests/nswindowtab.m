// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowTab.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSWindowTab *tab = [[NSWindowTab alloc] init];
    tab.title = @"Example";
    tab.identifier = @"example";
    tab.minimumSize = NSMakeSize(120.0, 24.0);
    tab.closeButtonVisible = NO;
    if (![tab.title isEqualToString:@"Example"] ||
        ![tab.identifier isEqualToString:@"example"] ||
        !NSEqualSizes(tab.minimumSize, NSMakeSize(120.0, 24.0)) ||
        tab.closeButtonVisible)
        return 1;
    return 0;
}
