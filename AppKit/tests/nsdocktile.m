// SPDX-License-Identifier: MIT
#import <AppKit/NSDockTile.h>

int main(void)
{
    NSObject *owner = [NSObject new];
    NSDockTile *tile = [[NSDockTile alloc] initWithOwner:owner];
    if (tile.owner != owner || tile.size.width <= 0.0 || tile.size.height <= 0.0)
        return 1;
    tile.badgeLabel = @"3";
    tile.showsApplicationBadge = 1;
    if (![tile.badgeLabel isEqualToString:@"3"] || !tile.showsApplicationBadge)
        return 2;
    tile.showsApplicationBadge = 0;
    return tile.showsApplicationBadge ? 3 : 0;
}
