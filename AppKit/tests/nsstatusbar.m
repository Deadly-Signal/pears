// SPDX-License-Identifier: MIT
// Focused NSStatusBar singleton, item ordering, and invalid-length fixture.
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSStatusItem.h>
#import <math.h>

@interface NSStatusBar (PearsStatusBarLifecycleFixture)
- (void)_statusItemIsDeallocing:(NSStatusItem *)item;
@end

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
    if (bar.numberOfStatusItems != 1 || [bar statusItemAtIndex:0] != item ||
        [bar statusItemAtIndex:1] != nil || [bar indexOfStatusItem:item] != 0)
        return 6;
    [independentBar removeStatusItem:item];
    if (item.statusBar != bar)
        return 7;

    NSStatusItem *secondItem = [bar statusItemWithLength:48.0];
    if (secondItem == nil || bar.numberOfStatusItems != 2 ||
        [bar statusItemAtIndex:1] != secondItem ||
        [bar indexOfStatusItem:secondItem] != 1)
        return 8;
    [bar removeStatusItem:item];
    if (item.statusBar != nil || bar.numberOfStatusItems != 1 ||
        [bar statusItemAtIndex:0] != secondItem ||
        [bar indexOfStatusItem:item] != -1)
        return 9;
    [bar removeStatusItem:item];
    if (item.statusBar != nil)
        return 10;
    [bar removeStatusItem:secondItem];
    if (bar.numberOfStatusItems != 0 || [bar statusItemAtIndex:0] != nil)
        return 11;

    NSStatusItem *lifecycleItem = [bar statusItemWithLength:24.0];
    if (lifecycleItem == nil || bar.numberOfStatusItems != 1)
        return 12;
    [bar _statusItemIsDeallocing:lifecycleItem];
    if (bar.numberOfStatusItems != 0 || lifecycleItem.statusBar != nil ||
        [bar indexOfStatusItem:lifecycleItem] != -1)
        return 13;

    return 0;
}
