// SPDX-License-Identifier: MIT
#import <AppKit/NSToolTip.h>
#import <AppKit/NSToolTipManager.h>
#import <assert.h>

int main(void) {
    NSToolTip *tip = [[NSToolTip alloc] initWithView:nil cell:nil owner:nil ownerIsDisplayDelegate:0 data:NULL trackingRect:CGRectMake(1, 2, 3, 4) string:@"help"];
    assert(tip.trackingRect.size.width == 3);
    assert([tip.string isEqualToString:@"help"]);
    tip.string = @"updated";
    assert([tip.string isEqualToString:@"updated"]);
    assert([NSToolTipManager sharedToolTipManager] == [NSToolTipManager sharedToolTipManager]);
    return 0;
}
