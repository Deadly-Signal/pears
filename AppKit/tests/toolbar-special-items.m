// SPDX-License-Identifier: MIT
// Cross-link state checks for the two Finder toolbar item subclasses.
#import <AppKit/NSMenuToolbarItem.h>
#import <AppKit/NSSearchToolbarItem.h>
#import <Foundation/NSArray.h>

@interface NSToolbar (ToolbarSpecialItemsFixture)
- (void)pearsSetAvailableWidth:(double)width;
- (NSArray *)pearsClippedItems;
@end

@interface ToolbarItemValidationFixture : NSObject
@property (nonatomic) BOOL nextResult;
@property (nonatomic) NSUInteger validationCalls;
- (BOOL)validateToolbarItem:(NSToolbarItem *)item;
@end

@implementation ToolbarItemValidationFixture
- (BOOL)validateToolbarItem:(NSToolbarItem *)item
{
    (void)item;
    self.validationCalls++;
    return self.nextResult;
}
@end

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
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"validation"];
    NSToolbarItem *item =
        [[NSToolbarItem alloc] initWithItemIdentifier:@"validate"];
    ToolbarItemValidationFixture *validator =
        [[ToolbarItemValidationFixture alloc] init];
    item.target = validator;
    item.enabled = NO;
    validator.nextResult = YES;
    [toolbar insertItemWithItemIdentifier:@"validate" atIndex:0];
    item = toolbar.items.firstObject;
    item.target = validator;
    item.enabled = NO;
    [item validate];
    if (!item.isEnabled)
        return 3;
    item.autovalidates = NO;
    item.enabled = NO;
    validator.nextResult = YES;
    [toolbar validateVisibleItems];
    if (item.isEnabled || item.autovalidates)
        return 4;
    NSToolbar *selectionToolbar =
        [[NSToolbar alloc] initWithIdentifier:@"selection"];
    [selectionToolbar insertItemWithItemIdentifier:@"first" atIndex:0];
    [selectionToolbar insertItemWithItemIdentifier:@"second" atIndex:1];
    selectionToolbar.selectedItemIdentifier = @"first";
    if (![selectionToolbar.selectedItemIdentifier isEqualToString:@"first"])
        return 6;
    NSToolbarItem *first = selectionToolbar.items.firstObject;
    first.hidden = YES;
    if (selectionToolbar.selectedItemIdentifier != nil)
        return 7;
    selectionToolbar.selectedItemIdentifier = @"second";
    [selectionToolbar removeItemWithItemIdentifier:@"second"];
    if (selectionToolbar.selectedItemIdentifier != nil)
        return 8;
    NSToolbar *overflowToolbar =
        [[NSToolbar alloc] initWithIdentifier:@"overflow"];
    [overflowToolbar insertItemWithItemIdentifier:@"a" atIndex:0];
    [overflowToolbar insertItemWithItemIdentifier:@"b" atIndex:1];
    [overflowToolbar insertItemWithItemIdentifier:@"c" atIndex:2];
    [overflowToolbar.items[0] setVisibilityPriority:10];
    [overflowToolbar.items[1] setVisibilityPriority:1];
    [overflowToolbar.items[2] setVisibilityPriority:1];
    [overflowToolbar pearsSetAvailableWidth:70.0];
    NSToolbarItem *firstVisible = overflowToolbar.visibleItems.firstObject;
    NSToolbarItem *firstClipped = overflowToolbar.pearsClippedItems[0];
    if (overflowToolbar.visibleItems.count != 1 ||
        ![firstVisible.itemIdentifier isEqualToString:@"a"] ||
        [overflowToolbar.pearsClippedItems count] != 2 ||
        ![firstClipped.itemIdentifier isEqualToString:@"b"])
        return 9;
    firstClipped.enabled = NO;
    firstClipped.target = validator;
    [overflowToolbar validateVisibleItems];
    if (!firstClipped.isEnabled || validator.validationCalls != 1 ||
        overflowToolbar.visibleItems.count != 1 ||
        overflowToolbar.pearsClippedItems.count != 2)
        return 10;
    if (![item validateMenuItem:nil] || !item.isEnabled)
        return 5;
    if (!searchItem.isEditing || menuItem.showsIndicator ||
        ![searchItem.stringValue isEqualToString:@"readme"] ||
        searchItem.preferredWidthForSearchField != 220.0)
        return 1;
    [searchItem cancel];
    [searchItem endSearchSession];
    return !searchItem.isEditing && [searchItem.stringValue isEqualToString:@""]
        ? 0 : 2;
}
