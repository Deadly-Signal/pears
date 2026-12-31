// SPDX-License-Identifier: MIT
// Checks the separator toolbar item's factory and default thickness.
#import <AppKit/NSSeparatorToolbarItem.h>

int main(void)
{
    NSSeparatorToolbarItem *item =
        [NSSeparatorToolbarItem separatorToolbarItemWithIdentifier:@"separator"
            trackingSplitView:nil dividerIndex:2];
    return item != nil && [item.itemIdentifier isEqualToString:@"separator"] &&
        item.separatorThickness == 1.0 ? 0 : 1;
}
