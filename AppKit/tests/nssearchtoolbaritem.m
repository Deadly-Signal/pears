// SPDX-License-Identifier: MIT
// Search toolbar item state, dimensions, label and field forwarding fixture.
#import <AppKit/NSSearchToolbarItem.h>
#import <AppKit/NSSearchField.h>

int main(void)
{
    NSSearchToolbarItem *item = [[NSSearchToolbarItem alloc]
        initWithItemIdentifier:@"search"];
    NSSearchField *field = [[NSSearchField alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 28)];
    item.searchField = field;
    item.stringValue = @"kiwi";
    item.placeholderString = @"Find";
    item.label = @"Search";
    item.preferredWidthForSearchField = 240.0;
    item.minimumWidthForSearchFieldRepresentation = 80.0;
    item.resignsFirstResponderWithCancel = YES;
    if (item.searchField != field || item.view != field ||
        ![field.stringValue isEqualToString:@"kiwi"] ||
        ![field.placeholderString isEqualToString:@"Find"] ||
        ![item.label isEqualToString:@"Search"] ||
        item.preferredWidthForSearchFieldRepresentation != 240.0 ||
        item.minimumWidthForSearchFieldRepresentation != 80.0 ||
        !item.resignsFirstResponderWithCancel) return 1;

    [item beginSearchSession];
    if (!item.isEditing) return 2;
    [item endSearchInteraction];
    if (item.isEditing) return 3;
    [item _bridgedSearchFieldDidBeginEditing];
    if (!item.isEditing) return 4;
    [item _bridgedSearchFieldDidEndEditing];
    if (item.isEditing) return 5;
    NSSearchField *replacement = [[NSSearchField alloc]
        initWithFrame:NSMakeRect(0, 0, 180, 28)];
    item.stringValue = @"cached";
    item.placeholderString = @"Replace";
    item.searchField = replacement;
    if (item.view != replacement || item.searchField != replacement ||
        ![replacement.stringValue isEqualToString:@"cached"] ||
        ![replacement.placeholderString isEqualToString:@"Replace"]) return 6;
    return 0;
}
