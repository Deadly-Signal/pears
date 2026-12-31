// SPDX-License-Identifier: MIT
#import <AppKit/NSInspectorBar.h>

int main(void)
{
    NSInspectorBar *bar = [[NSInspectorBar alloc] init];
    [bar setDefaultItemIdentifiers:@[@"one", @"two"]];
    if (bar.items.count != 2 || [bar itemForIdentifier:@"one"] == nil)
        return 1;
    [bar setVisible:YES];
    if (!bar.isVisible)
        return 2;
    bar.showsBaselineSeparator = YES;
    return bar.showsBaselineSeparator ? 0 : 3;
}
