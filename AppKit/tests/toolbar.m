// SPDX-License-Identifier: MIT
// Cross-check toolbar ownership, item state, and group selection behavior.
#import <AppKit/NSToolbar.h>
#import <Foundation/NSArray.h>

@interface ToolbarDelegate : NSObject <NSToolbarDelegate>
@end

@implementation ToolbarDelegate
- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar
{
    (void)toolbar;
    return @[@"back", @"search"];
}
- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar
{
    (void)toolbar;
    return @[@"search", @"back"];
}
- (BOOL)toolbar:(NSToolbar *)toolbar itemIdentifier:(NSString *)identifier
    canBeInsertedAtIndex:(NSInteger)index
{
    (void)toolbar;
    return ![identifier isEqualToString:@"back"] || index == 0;
}
- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar
    itemForItemIdentifier:(NSString *)identifier
    willBeInsertedIntoToolbar:(BOOL)flag
{
    (void)toolbar;
    (void)flag;
    NSToolbarItem *item = [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
    item.title = [identifier uppercaseString];
    return item;
}
@end

@interface ToolbarValidationTarget : NSObject
@property (nonatomic) BOOL allowsItem;
- (BOOL)validateToolbarItem:(NSToolbarItem *)item;
@end

@implementation ToolbarValidationTarget
- (BOOL)validateToolbarItem:(NSToolbarItem *)item
{
    (void)item;
    return self.allowsItem;
}
@end

int main(void)
{
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"main"];
    ToolbarDelegate *delegate = [[ToolbarDelegate alloc] init];
    toolbar.delegate = delegate;
    if (toolbar._allowedItemIdentifiers.count != 2 ||
        toolbar._defaultItems.count != 2 ||
        ![[[toolbar._defaultItems objectAtIndex:0] title] isEqualToString:@"SEARCH"])
        return 5;
    [toolbar insertItemWithItemIdentifier:@"back" atIndex:0];
    [toolbar insertItemWithItemIdentifier:@"back" atIndex:1];
    [toolbar insertItemWithItemIdentifier:@"search" atIndex:1];
    [toolbar insertItemWithItemIdentifier:@"not-allowed" atIndex:2];
    if (toolbar.items.count != 2)
        return 6;
    NSToolbarItem *item = [toolbar.items objectAtIndex:0];
    item.title = @"Back";
    item.label = @"Go back";
    item.paletteLabel = @"Back";
    item.toolTip = @"Previous location";
    item.tag = 7;
    item.enabled = NO;
    if (toolbar.items.count != 2 || toolbar.itemIdentifiers.count != 2 ||
        toolbar.visibleItems.count != 2 ||
        item.toolbar != toolbar || item.tag != 7 || item.enabled ||
        ![item.title isEqualToString:@"Back"] ||
        ![item.label isEqualToString:@"Go back"] ||
        ![item.toolTip isEqualToString:@"Previous location"])
        return 1;

    ToolbarValidationTarget *validationTarget =
        [[ToolbarValidationTarget alloc] init];
    validationTarget.allowsItem = YES;
    item.target = validationTarget;
    [toolbar validateVisibleItems];
    if (!item.enabled)
        return 7;
    validationTarget.allowsItem = NO;
    [toolbar validateVisibleItems];
    if (item.enabled)
        return 8;

    NSToolbarItemGroup *group = [[NSToolbarItemGroup alloc] initWithItemIdentifier:@"view"];
    group.subitems = toolbar.items;
    group.selectionMode = 1;
    group.selectedIndex = 1;
    if (group.subitems.count != 2 || group.selectedIndex != 1 ||
        group.selectionMode != 1)
        return 2;
    [toolbar removeItemWithItemIdentifier:@"back"];
    if (toolbar.items.count != 1 ||
        ![[toolbar.itemIdentifiers objectAtIndex:0] isEqualToString:@"search"])
        return 3;
    [toolbar removeItemAtIndex:0];
    return toolbar.items.count == 0 ? 0 : 4;
}
