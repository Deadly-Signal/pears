// SPDX-License-Identifier: MIT
// Cross-check toolbar ownership, item state, and group selection behavior.
#import <AppKit/NSToolbar.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSUserDefaults.h>

@interface NSToolbar (LayoutFixture)
- (void)pearsSetAvailableWidth:(double)width;
- (NSArray *)pearsClippedItems;
- (BOOL)pearsHasOverflowItems;
@end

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
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults removeObjectForKey:@"NSToolbar.Configuration.main"];
    [defaults removeObjectForKey:@"NSToolbar.Configuration.fixture"];
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"main"];
    ToolbarDelegate *delegate = [[ToolbarDelegate alloc] init];
    toolbar.delegate = delegate;
    toolbar.allowsUserCustomization = 1;
    toolbar.allowsDisplayModeCustomization = 1;
    toolbar.autosavesConfiguration = 1;
    if (!toolbar.allowsUserCustomization ||
        !toolbar.allowsDisplayModeCustomization ||
        !toolbar.autosavesConfiguration)
        return 9;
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
    toolbar.selectedItemIdentifier = @"search";
    NSDictionary *saved = [defaults dictionaryForKey:
        @"NSToolbar.Configuration.main"];
    if (![saved[@"itemIdentifiers"] isEqual:@[@"back", @"search"]] ||
        ![saved[@"selectedItemIdentifier"] isEqual:@"search"])
        return 10;

    NSToolbar *restored = [[NSToolbar alloc] initWithIdentifier:@"restore"];
    restored.delegate = delegate;
    [toolbar saveConfigurationUsingName:@"fixture"];
    if (![restored setConfigurationUsingName:@"fixture"] ||
        ![restored.itemIdentifiers isEqual:@[@"back", @"search"]] ||
        ![restored.selectedItemIdentifier isEqual:@"search"] ||
        ![restored.configurationDictionary[@"itemIdentifiers"]
            isEqual:@[@"back", @"search"]])
        return 11;
    [defaults removeObjectForKey:@"NSToolbar.Configuration.fixture"];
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

    NSToolbar *layoutToolbar = [[NSToolbar alloc] initWithIdentifier:@"layout"];
    [layoutToolbar insertItemWithItemIdentifier:@"low-priority" atIndex:0];
    [layoutToolbar insertItemWithItemIdentifier:@"NSToolbarFlexibleSpaceItem" atIndex:1];
    [layoutToolbar insertItemWithItemIdentifier:@"high-priority" atIndex:2];
    NSArray *layoutItems = layoutToolbar.items;
    NSToolbarItem *lowPriority = layoutItems[0];
    NSToolbarItem *flexible = layoutItems[1];
    NSToolbarItem *highPriority = layoutItems[2];
    lowPriority.label = @"Navigate back";
    lowPriority.visibilityPriority = -100;
    lowPriority.minSize = NSMakeSize(80.0, 20.0);
    highPriority.label = @"Search";
    highPriority.visibilityPriority = 100;
    highPriority.minSize = NSMakeSize(60.0, 20.0);
    [layoutToolbar pearsSetAvailableWidth:100.0];
    NSArray *narrowVisibleItems = layoutToolbar.visibleItems;
    NSArray *narrowClippedItems = layoutToolbar.pearsClippedItems;
    if (narrowVisibleItems.count != 2 || narrowVisibleItems[0] != flexible ||
        narrowVisibleItems[1] != highPriority || narrowClippedItems.count != 1 ||
        narrowClippedItems[0] != lowPriority || lowPriority.visible ||
        !highPriority.visible || !layoutToolbar.pearsHasOverflowItems)
        return 12;
    [layoutToolbar pearsSetAvailableWidth:200.0];
    if (layoutToolbar.visibleItems.count != 3 ||
        layoutToolbar.pearsClippedItems.count != 0 || !lowPriority.visible)
        return 13;

    /* Window width changes feed the same layout input used by visibleItems. */
    NSWindow *layoutWindow = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(0.0, 0.0, 100.0, 300.0)
        styleMask:0 backing:0 defer:YES];
    layoutWindow.toolbar = layoutToolbar;
    if (layoutWindow.toolbar != layoutToolbar ||
        layoutToolbar.visibleItems.count != 2 ||
        layoutToolbar.pearsClippedItems.count != 1)
        return 14;
    [layoutWindow setContentSize:NSMakeSize(200.0, 300.0)];
    if (layoutToolbar.visibleItems.count != 3 ||
        layoutToolbar.pearsClippedItems.count != 0)
        return 15;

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
