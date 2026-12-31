// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarExtras.h>

int main(void) {
    NSToolbarFlexibleSpaceItem *flexible = [[NSToolbarFlexibleSpaceItem alloc] init];
    NSToolbarSpaceItem *space = [[NSToolbarSpaceItem alloc] init];
    NSToolbarSeparatorItem *separator = [[NSToolbarSeparatorItem alloc] init];
    if (![flexible isSpace] || ![space isSpace] ||
        ![flexible.itemIdentifier isEqualToString:[NSToolbarFlexibleSpaceItem itemIdentifier]] ||
        ![separator.itemIdentifier isEqualToString:[NSToolbarSeparatorItem itemIdentifier]])
        return 1;
    NSToolbarItemBadge *badge = [NSToolbarItemBadge badgeWithCount:7];
    if (![badge.string isEqualToString:@"7"])
        return 2;
    return 0;
}
