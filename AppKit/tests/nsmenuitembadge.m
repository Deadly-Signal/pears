// SPDX-License-Identifier: MIT
#import <AppKit/NSMenuItemBadge.h>

int main(void)
{
    NSMenuItemBadge *badge = [NSMenuItemBadge alertsWithCount:7];
    NSMenuItemBadge *copy = [badge copy];
    if (badge.itemCount != 7 || badge.isEmpty || ![badge isEqual:copy])
        return 1;
    badge.stringValue = @"!";
    return [badge.stringValue isEqual:@"!"] && ![badge isEqual:copy] ? 0 : 2;
}
