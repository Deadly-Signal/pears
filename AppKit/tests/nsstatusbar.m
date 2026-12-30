// SPDX-License-Identifier: MIT
// Focused NSStatusBar singleton and invalid-length factory fixture.
#import <AppKit/NSStatusBar.h>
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

    return 0;
}
