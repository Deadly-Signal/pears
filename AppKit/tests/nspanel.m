// SPDX-License-Identifier: MIT
// Cross-link the Tahoe NSPanel selected state API.
#import <AppKit/NSPanel.h>

int main(void)
{
    NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 240, 120)
                                                styleMask:0
                                                  backing:2
                                                    defer:NO];
    if (panel == nil)
        return 1;

    panel.floatingPanel = YES;
    panel.becomesKeyOnlyIfNeeded = YES;
    panel.worksWhenModal = YES;
    if (!panel.isFloatingPanel || !panel.becomesKeyOnlyIfNeeded ||
        !panel.worksWhenModal)
        return 2;

    panel.floatingPanel = NO;
    panel.becomesKeyOnlyIfNeeded = NO;
    panel.worksWhenModal = NO;
    return panel.isFloatingPanel || panel.becomesKeyOnlyIfNeeded ||
                   panel.worksWhenModal
               ? 3
               : 0;
}
