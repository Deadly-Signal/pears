// SPDX-License-Identifier: MIT
// Toolbar configuration, customization, item visibility and callback fixture.
#import <AppKit/NSToolbar.h>
#import <AppKit/NSMenuToolbarItem.h>
#import <AppKit/NSSearchToolbarItem.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSUserDefaults.h>

@interface ToolbarCustomizationDelegate : NSObject <NSToolbarDelegate>
@property (nonatomic) NSUInteger additions;
@property (nonatomic) NSUInteger removals;
@end

@implementation ToolbarCustomizationDelegate
- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar
{
    (void)toolbar;
    return @[@"first", @"second", @"menu", @"search"];
}
- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar
{
    (void)toolbar;
    return @[@"first", @"second"];
}
- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar
    itemForItemIdentifier:(NSString *)identifier
    willBeInsertedIntoToolbar:(BOOL)flag
{
    (void)toolbar;
    (void)flag;
    if ([identifier isEqualToString:@"menu"])
        return [[NSMenuToolbarItem alloc] initWithItemIdentifier:identifier];
    if ([identifier isEqualToString:@"search"])
        return [[NSSearchToolbarItem alloc] initWithItemIdentifier:identifier];
    return [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
}
- (void)toolbarWillAddItem:(NSNotification *)notification
{
    (void)notification;
    self.additions++;
}
- (void)toolbarDidRemoveItem:(NSNotification *)notification
{
    (void)notification;
    self.removals++;
}
@end

int main(void)
{
    ToolbarCustomizationDelegate *delegate =
        [[ToolbarCustomizationDelegate alloc] init];
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"custom-fixture"];
    toolbar.delegate = delegate;
    toolbar.allowsUserCustomization = YES;
    toolbar.autosavesConfiguration = YES;
    toolbar.itemIdentifiers = @[@"first", @"second"];
    if (toolbar.items.count != 2 || delegate.additions != 2)
        return 1;

    NSToolbarItem *first = toolbar.items[0];
    NSToolbarItem *second = toolbar.items[1];
    toolbar.itemIdentifiers = @[@"second", @"first"];
    if (toolbar.items[0] != second || toolbar.items[1] != first ||
        delegate.additions != 2)
        return 8;
    toolbar.itemIdentifiers = @[@"first", @"second"];
    first.visibilityPriority = 10;
    first.hidden = YES;
    if (first.isVisible || toolbar.visibleItems.count != 1)
        return 2;
    first.hidden = NO;
    if (!first.isVisible)
        return 3;

    [toolbar insertItemWithItemIdentifier:@"menu" atIndex:1];
    [toolbar insertItemWithItemIdentifier:@"search" atIndex:2];
    if (![toolbar.items[1] isKindOfClass:[NSMenuToolbarItem class]] ||
        ![toolbar.items[2] isKindOfClass:[NSSearchToolbarItem class]])
        return 4;

    toolbar.selectedItemIdentifier = @"first";
    [toolbar saveConfigurationUsingName:toolbar.identifier];
    NSToolbar *restored = [[NSToolbar alloc] initWithIdentifier:toolbar.identifier];
    restored.delegate = delegate;
    if (![restored setConfigurationUsingName:restored.identifier] ||
        ![restored.itemIdentifiers isEqualToArray:toolbar.itemIdentifiers] ||
        ![restored.selectedItemIdentifier isEqualToString:@"first"])
        return 5;

    [toolbar removeItemWithItemIdentifier:@"menu"];
    if ([toolbar.itemIdentifiers containsObject:@"menu"] ||
        delegate.removals != 1)
        return 6;
    [toolbar runCustomizationPalette:nil];
    if (!toolbar.customizationPaletteIsRunning)
        return 7;
    return 0;
}
