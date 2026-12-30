// SPDX-License-Identifier: MIT
// Focused NSStatusBar singleton and invalid-length factory fixture.
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSStatusItem.h>
#import <math.h>

int main(void)
{
    NSStatusBar *bar = [NSStatusBar systemStatusBar];
    if (bar == nil || [NSStatusBar systemStatusBar] != bar)
        return 1;

    if ([bar statusItemWithLength:-3.0] != nil ||
        [bar statusItemWithLength:NAN] != nil ||
        [bar statusItemWithLength:INFINITY] != nil)
        return 2;

    if (bar.isVertical || bar.thickness <= 0.0 || !isfinite(bar.thickness))
        return 3;

    NSStatusBar *independentBar = [[NSStatusBar alloc] init];
    if (independentBar == nil || independentBar == bar ||
        [NSStatusBar systemStatusBar] != bar)
        return 4;

    NSStatusItem *item = [bar statusItemWithLength:32.0];
    if (item == nil || item.statusBar != bar)
        return 5;
    [independentBar removeStatusItem:item];
    if (item.statusBar != bar)
        return 6;

    [bar removeStatusItem:item];
    if (item.statusBar != nil)
        return 7;
    [bar removeStatusItem:item];
    if (item.statusBar != nil)
        return 8;

    return 0;
}
