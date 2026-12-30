// SPDX-License-Identifier: MIT
// Focused regression checks for toolbar sizing and special-item synchronization.
#import <AppKit/NSToolbar.h>
#import <AppKit/NSMenuToolbarItem.h>
#import <AppKit/NSSearchToolbarItem.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSSearchField.h>
#import <Foundation/NSArray.h>

@interface NSMenuToolbarItem (ToolbarBatchControl)
- (NSView *)_control;
- (void)_configureControlRepresentation;
@end

@interface NSToolbar (ToolbarBatchLayout)
- (void)pearsSetAvailableWidth:(double)width;
- (NSArray *)pearsClippedItems;
@end

int main(void)
{
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"batch"];
    [toolbar insertItemWithItemIdentifier:@"NSToolbarFixedSpaceItem" atIndex:0];
    [toolbar insertItemWithItemIdentifier:@"NSToolbarFlexibleSpaceItem" atIndex:1];
    [toolbar insertItemWithItemIdentifier:@"menu" atIndex:2];
    [toolbar insertItemWithItemIdentifier:@"search" atIndex:3];
    NSMenuToolbarItem *menuItem = (id)[toolbar.items objectAtIndex:2];
    NSSearchToolbarItem *searchItem = (id)[toolbar.items objectAtIndex:3];
    menuItem.title = @"Actions";
    menuItem.enabled = NO;
    [menuItem _configureControlRepresentation];
    if ([menuItem _control] && [(id)[menuItem _control] isEnabled])
        return 1;
    NSSearchField *field = [[NSSearchField alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 24)];
    searchItem.searchField = field;
    searchItem.stringValue = @"query";
    searchItem.placeholderString = @"Find";
    searchItem.preferredWidthForSearchField = 180.0;
    if (![field.stringValue isEqualToString:@"query"] ||
        ![field.placeholderString isEqualToString:@"Find"] ||
        searchItem.minSize.width < 180.0)
        return 2;
    [toolbar pearsSetAvailableWidth:90.0];
    return toolbar.pearsClippedItems.count > 0 ? 0 : 3;
}
