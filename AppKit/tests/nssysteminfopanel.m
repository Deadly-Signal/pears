// SPDX-License-Identifier: MIT
#import <AppKit/NSSystemInfoPanel.h>

int main(void)
{
    NSSystemInfoPanel *first = [NSSystemInfoPanel sharedInfoPanel];
    NSSystemInfoPanel *second = [NSSystemInfoPanel sharedInfoPanel];
    if (first != second)
        return 1;
    [NSSystemInfoPanel updateOptionsWithApplicationName:@"Test App"];
    return [[first applicationName] isEqualToString:@"Test App"] ? 0 : 2;
}
