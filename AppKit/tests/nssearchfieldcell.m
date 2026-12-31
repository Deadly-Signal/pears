// SPDX-License-Identifier: MIT
// Minimal search-field cell geometry and recent-search fixture.
#import <AppKit/NSSearchFieldCell.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSSearchFieldCell *cell = [[NSSearchFieldCell alloc] initTextCell:@""];
    if (cell == nil)
        return 1;
    NSRect bounds = NSMakeRect(0, 0, 180, 24);
    NSRect search = [cell searchButtonRectForBounds:bounds];
    NSRect text = [cell searchTextRectForBounds:bounds];
    NSRect cancel = [cell cancelButtonRectForBounds:bounds];
    if (NSMaxX(search) > NSMinX(text) || NSMaxX(text) > NSMinX(cancel))
        return 2;
    cell.maximumRecents = 2;
    [cell _addStringToRecentSearches:@"first"];
    [cell _addStringToRecentSearches:@"second"];
    [cell _addStringToRecentSearches:@"third"];
    if (cell.recentSearches.count != 2)
        return 3;
    return 0;
}
