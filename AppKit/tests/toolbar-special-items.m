// SPDX-License-Identifier: MIT
// Cross-link state checks for the two Finder toolbar item subclasses.
#import <AppKit/NSMenuToolbarItem.h>
#import <AppKit/NSSearchToolbarItem.h>

int main(void)
{
    NSMenuToolbarItem *menuItem =
        [[NSMenuToolbarItem alloc] initWithItemIdentifier:@"menu"];
    menuItem.showsIndicator = NO;
    NSSearchToolbarItem *searchItem =
        [[NSSearchToolbarItem alloc] initWithItemIdentifier:@"search"];
    searchItem.stringValue = @"readme";
    searchItem.placeholderString = @"Search";
    searchItem.preferredWidthForSearchField = 220.0;
    [searchItem beginSearchSession];
    if (!searchItem.isEditing || menuItem.showsIndicator ||
        ![searchItem.stringValue isEqualToString:@"readme"] ||
        searchItem.preferredWidthForSearchField != 220.0)
        return 1;
    [searchItem cancel];
    [searchItem endSearchSession];
    return !searchItem.isEditing && [searchItem.stringValue isEqualToString:@""]
        ? 0 : 2;
}
