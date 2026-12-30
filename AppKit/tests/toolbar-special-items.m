// SPDX-License-Identifier: MIT
// Cross-link state checks for the two Finder toolbar item subclasses.
#import <AppKit/NSMenuToolbarItem.h>
#import <AppKit/NSSearchToolbarItem.h>
#import <Foundation/NSArray.h>

@interface ToolbarItemValidationFixture : NSObject
@property (nonatomic) BOOL nextResult;
- (BOOL)validateToolbarItem:(NSToolbarItem *)item;
@end

@implementation ToolbarItemValidationFixture
- (BOOL)validateToolbarItem:(NSToolbarItem *)item
{
    (void)item;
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
