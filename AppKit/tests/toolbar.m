// SPDX-License-Identifier: MIT
// Cross-check toolbar ownership, item state, and group selection behavior.
#import <AppKit/NSToolbar.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSAccessibility.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSUserDefaults.h>

@interface NSToolbar (LayoutFixture)
- (void)pearsSetAvailableWidth:(double)width;
- (NSArray *)pearsClippedItems;
- (BOOL)pearsHasOverflowItems;
- (NSView *)pearsToolbarView;
- (NSMenu *)pearsOverflowMenu;
@end

@interface NSToolbarItem (OverflowRepresentationFixture)
- (NSMenuItem *)_menuFormRepresentationForOverflowMenu;
@end

@interface NSToolbarItemGroup (ToolbarGroupActionFixture)
- (void)_performToolbarGroupAction:(id)sender;
@end

@interface NSView (ToolbarAccessibilityFixture)
- (id)accessibilityRoleAttribute;
- (id)accessibilityLabelAttribute;
- (id)accessibilityOverflowButtonAttribute;
- (signed char)accessibilityIsOverflowButtonAttributeSettable;
@end

@interface ToolbarOverflowTarget : NSObject
@property (nonatomic) NSUInteger actionCount;
- (void)runOverflowAction:(id)sender;
@end

@implementation ToolbarOverflowTarget
- (void)runOverflowAction:(id)sender
{
    (void)sender;
    self.actionCount++;
}
@end

@interface ToolbarDelegate : NSObject <NSToolbarDelegate>
@property (nonatomic) NSUInteger willAddCount;
@property (nonatomic) NSUInteger didRemoveCount;
@property (nonatomic) BOOL notificationsDescribeExpectedItem;
@property (nonatomic, copy) NSArray *selectableIdentifiers;
@end

@implementation ToolbarDelegate
- (void)toolbarWillAddItem:(NSNotification *)notification
{
    NSToolbarItem *item = notification.userInfo[@"item"];
    self.willAddCount++;
    self.notificationsDescribeExpectedItem =
        [notification.name isEqualToString:NSToolbarWillAddItemNotification] &&
        notification.object != nil && item != nil &&
        item.toolbar == nil;
}
- (void)toolbarDidRemoveItem:(NSNotification *)notification
{
    NSToolbarItem *item = notification.userInfo[@"item"];
    self.didRemoveCount++;
    self.notificationsDescribeExpectedItem =
        [notification.name isEqualToString:NSToolbarDidRemoveItemNotification] &&
        notification.object != nil && item != nil &&
        item.toolbar == nil;
}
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
- (NSArray *)toolbarSelectableItemIdentifiers:(NSToolbar *)toolbar
{
    (void)toolbar;
    return self.selectableIdentifiers;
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

@interface ToolbarGroupDelegate : NSObject <NSToolbarDelegate>
@property (nonatomic, strong) NSToolbarItemGroup *group;
@end

@implementation ToolbarGroupDelegate
- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar
    itemForItemIdentifier:(NSString *)identifier
    willBeInsertedIntoToolbar:(BOOL)flag
{
    (void)toolbar;
    (void)flag;
    if ([identifier isEqualToString:@"group"])
        return self.group;
    return [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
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
    NSToolbar *identifierToolbar =
        [[NSToolbar alloc] initWithIdentifier:@"identifiers"];
    [identifierToolbar setItemIdentifiers:
        @[ @"first", [[NSObject alloc] init], @"first", @"", @"second" ]];
    [identifierToolbar insertItemWithItemIdentifier:
        (id)[[NSObject alloc] init] atIndex:1];
    if (![identifierToolbar.itemIdentifiers isEqual:@[@"first", @"second"]] ||
        identifierToolbar.items.count != 2)
        return 38;
    ToolbarDelegate *delegate = [[ToolbarDelegate alloc] init];
    toolbar.delegate = delegate;
    toolbar.allowsUserCustomization = 1;
    toolbar.allowsDisplayModeCustomization = 1;
    toolbar.autosavesConfiguration = 1;
    if (!toolbar.allowsUserCustomization ||
        !toolbar.allowsDisplayModeCustomization ||
        !toolbar.autosavesConfiguration)
        return 9;
    if (toolbar.displayMode != 0 || toolbar.sizeMode != 0 || !toolbar.visible)
        return 29;
    toolbar.displayMode = 2;
    toolbar.sizeMode = 2;
    toolbar.visible = NO;
    if (toolbar.displayMode != 2 || toolbar.sizeMode != 2 || toolbar.visible)
        return 30;
    toolbar.displayMode = 4;
    toolbar.sizeMode = 3;
    if (toolbar.displayMode != 2 || toolbar.sizeMode != 2)
        return 31;
    toolbar.displayMode = 0;
    if (toolbar.displayMode != 1)
        return 34;
    toolbar.displayMode = 2;
    toolbar.visible = YES;
    toolbar.allowsUserCustomization = NO;
    [toolbar runCustomizationPalette:nil];
    if (toolbar.customizationPaletteIsRunning)
        return 24;
    toolbar.allowsUserCustomization = YES;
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
    delegate.selectableIdentifiers = @[@"search"];
    if (toolbar._selectableItems.count != 1 ||
        toolbar._selectableItems[0] != toolbar.items[1])
        return 28;
    if (delegate.willAddCount != 2 || delegate.didRemoveCount != 0 ||
        !delegate.notificationsDescribeExpectedItem)
        return 27;
    toolbar.selectedItemIdentifier = @"search";
    toolbar.selectedItemIdentifier = @"back";
    if (![toolbar.selectedItemIdentifier isEqualToString:@"search"])
        return 32;
    NSDictionary *saved = [defaults dictionaryForKey:
        @"NSToolbar.Configuration.main"];
    if (![saved[@"itemIdentifiers"] isEqual:@[@"back", @"search"]] ||
        ![saved[@"selectedItemIdentifier"] isEqual:@"search"])
        return 10;

    NSToolbar *restored = [[NSToolbar alloc] initWithIdentifier:@"restore"];
    restored.delegate = delegate;
    delegate.selectableIdentifiers = @[@"search"];
    [toolbar saveConfigurationUsingName:@"fixture"];
    if (![restored setConfigurationUsingName:@"fixture"] ||
        ![restored.itemIdentifiers isEqual:@[@"back", @"search"]] ||
        ![restored.selectedItemIdentifier isEqual:@"search"] ||
        ![restored.configurationDictionary[@"itemIdentifiers"]
            isEqual:@[@"back", @"search"]])
        return 11;
    NSToolbar *restrictedRestore = [[NSToolbar alloc]
        initWithIdentifier:@"restricted-restore"];
    ToolbarDelegate *restrictingDelegate = [[ToolbarDelegate alloc] init];
    restrictingDelegate.selectableIdentifiers = @[@"search"];
    restrictedRestore.delegate = restrictingDelegate;
    [defaults setObject:@{ @"itemIdentifiers": @[@"search", @"back"],
                           @"selectedItemIdentifier": @"search" }
                 forKey:@"NSToolbar.Configuration.rejected"];
    [restrictedRestore insertItemWithItemIdentifier:@"search" atIndex:0];
    if ([restrictedRestore setConfigurationUsingName:@"rejected"] ||
        ![restrictedRestore.itemIdentifiers isEqual:@[@"search"]] ||
        ![restrictedRestore.selectedItemIdentifier isEqual:@"search"])
        return 33;
    [defaults removeObjectForKey:@"NSToolbar.Configuration.rejected"];
    [defaults removeObjectForKey:@"NSToolbar.Configuration.fixture"];
    [toolbar runCustomizationPalette:nil];
    NSWindow *customizationWindow = [NSApplication sharedApplication].keyWindow;
    NSArray<NSView *> *customizationControls = customizationWindow.contentView.subviews;
    if (!toolbar.customizationPaletteIsRunning || customizationControls.count != 3 ||
        customizationWindow.firstResponder != customizationControls[0] ||
        customizationControls[0].nextKeyView != customizationControls[1] ||
        customizationControls[1].nextKeyView != customizationControls[2] ||
        customizationControls[2].nextKeyView != customizationControls[0] ||
        customizationControls[0].previousKeyView != customizationControls[2])
        return 25;
    [customizationWindow close];
    if (toolbar.customizationPaletteIsRunning)
        return 26;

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
    ToolbarOverflowTarget *overflowTarget = [[ToolbarOverflowTarget alloc] init];
    NSMenuItem *customOverflowRepresentation = [[NSMenuItem alloc]
        initWithTitle:@"Custom back" action:@selector(runOverflowAction:)
        keyEquivalent:@""];
    customOverflowRepresentation.target = overflowTarget;
    lowPriority.menuFormRepresentation = customOverflowRepresentation;
    if ([lowPriority _menuFormRepresentationForOverflowMenu] !=
        customOverflowRepresentation)
        return 23;
    highPriority.label = @"Search";
    highPriority.visibilityPriority = 100;
    highPriority.minSize = NSMakeSize(60.0, 20.0);
    NSView *layoutProbe = [layoutToolbar pearsToolbarView];
    layoutProbe.frame = NSMakeRect(0.0, 0.0, 260.0, 38.0);
    layoutToolbar.displayMode = 1;
    NSButton *searchButton = (NSButton *)[layoutProbe.subviews lastObject];
    if (![searchButton.title isEqualToString:@""])
        return 35;
    layoutToolbar.displayMode = 2;
    searchButton = (NSButton *)[layoutProbe.subviews lastObject];
    if (![searchButton.title isEqualToString:@"Search"])
        return 36;
    layoutToolbar.sizeMode = 2;
    if (fabs(NSHeight(searchButton.frame) - 30.0) > 0.01)
        return 37;
    layoutToolbar.sizeMode = 1;
    [layoutToolbar pearsSetAvailableWidth:100.0];
    NSArray *narrowVisibleItems = layoutToolbar.visibleItems;
    NSArray *narrowClippedItems = layoutToolbar.pearsClippedItems;
    if (narrowVisibleItems.count != 2 || narrowVisibleItems[0] != flexible ||
        narrowVisibleItems[1] != highPriority || narrowClippedItems.count != 1 ||
        narrowClippedItems[0] != lowPriority || lowPriority.visible ||
        !highPriority.visible || !layoutToolbar.pearsHasOverflowItems)
        return 12;
    NSMenu *overflowMenu = layoutToolbar.pearsOverflowMenu;
    NSMenuItem *overflowEntry = [overflowMenu itemAtIndex:0];
    if (overflowMenu.numberOfItems != 1 ||
        ![overflowEntry.title isEqualToString:@"Custom back"] ||
        overflowEntry.representedObject != lowPriority ||
        overflowEntry.target != overflowTarget ||
        overflowEntry.action != @selector(runOverflowAction:))
        return 21;
    [overflowMenu performActionForItemAtIndex:0];
    if (overflowTarget.actionCount != 1)
        return 22;
    [layoutToolbar pearsSetAvailableWidth:200.0];
    if (layoutToolbar.visibleItems.count != 3 ||
        layoutToolbar.pearsClippedItems.count != 0 || !lowPriority.visible)
        return 13;

    /* Window width changes feed the same layout input used by visibleItems. */
    NSWindow *layoutWindow = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(0.0, 0.0, 100.0, 300.0)
        styleMask:0 backing:2 defer:NO];
    NSView *documentView = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 300.0)];
    layoutWindow.contentView = documentView;
    layoutWindow.toolbar = layoutToolbar;
    NSView *toolbarView = [layoutToolbar pearsToolbarView];
    NSButton *accessibleOverflowButton =
        [toolbarView accessibilityOverflowButtonAttribute];
    BOOL hasOverflowButton = NO;
    for (NSView *toolbarSubview in toolbarView.subviews)
        if ([toolbarSubview isKindOfClass:[NSButton class]] &&
            [[(NSButton *)toolbarSubview title] isEqualToString:@"…"])
            hasOverflowButton = YES;
    if (layoutWindow.toolbar != layoutToolbar ||
        layoutWindow.contentView != documentView ||
        documentView.superview == nil ||
        fabs(NSHeight(documentView.frame) - 262.0) > 0.01 ||
        toolbarView.superview == nil || toolbarView.subviews.count != 2 ||
        !hasOverflowButton ||
        ![[toolbarView accessibilityRoleAttribute]
            isEqualToString:NSAccessibilityToolbarRole] ||
        accessibleOverflowButton == nil ||
        ![[accessibleOverflowButton accessibilityRoleAttribute]
            isEqualToString:NSAccessibilityButtonRole] ||
        ![[accessibleOverflowButton accessibilityLabelAttribute]
            isEqualToString:@"More toolbar items"] ||
        [toolbarView accessibilityIsOverflowButtonAttributeSettable] != 0 ||
        layoutToolbar.visibleItems.count != 2 ||
        layoutToolbar.pearsClippedItems.count != 1)
        return 14;
    if (toolbarView.subviews.count != 2 ||
        toolbarView.subviews[0].nextKeyView != toolbarView.subviews[1] ||
        toolbarView.subviews[1].nextKeyView != nil)
        return 39;
    [layoutWindow setContentSize:NSMakeSize(200.0, 300.0)];
    if (layoutToolbar.visibleItems.count != 3 ||
        layoutToolbar.pearsClippedItems.count != 0 ||
        toolbarView.subviews.count != 2 ||
        [toolbarView accessibilityOverflowButtonAttribute] != nil ||
        toolbarView.subviews[0].nextKeyView != toolbarView.subviews[1] ||
        toolbarView.subviews[1].nextKeyView != nil)
        return 15;
    NSView *replacementDocument = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 200.0, 300.0)];
    layoutWindow.contentView = replacementDocument;
    if (layoutWindow.contentView != replacementDocument ||
        replacementDocument.superview == nil || toolbarView.superview == nil ||
        fabs(NSHeight(replacementDocument.frame) - 262.0) > 0.01)
        return 16;
    NSToolbar *replacementToolbar = [[NSToolbar alloc]
        initWithIdentifier:@"replacement-layout"];
    [replacementToolbar insertItemWithItemIdentifier:@"replacement" atIndex:0];
    layoutWindow.toolbar = replacementToolbar;
    NSView *replacementToolbarView = [replacementToolbar pearsToolbarView];
    if (layoutWindow.toolbar != replacementToolbar || toolbarView.superview != nil ||
        replacementToolbarView.superview == nil ||
        replacementToolbarView.subviews.count != 1)
        return 17;
    layoutWindow.contentView = nil;
    if (layoutWindow.contentView != nil || layoutWindow.toolbar != replacementToolbar ||
        replacementToolbarView.superview == nil)
        return 18;
    layoutWindow.contentView = replacementDocument;
    if (layoutWindow.contentView != replacementDocument ||
        replacementDocument.superview == nil)
        return 19;
    layoutWindow.toolbar = nil;
    if (layoutWindow.contentView != replacementDocument ||
        replacementDocument.superview != nil || toolbarView.superview != nil ||
        replacementToolbarView.superview != nil ||
        fabs(NSHeight(replacementDocument.frame) - 300.0) > 0.01)
        return 20;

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
    NSToolbarItem *groupFirst =
        [[NSToolbarItem alloc] initWithItemIdentifier:@"group-first"];
    NSToolbarItem *groupSecond =
        [[NSToolbarItem alloc] initWithItemIdentifier:@"group-second"];
    group.subitems = @[groupFirst, [[NSObject alloc] init], groupSecond];
    group.selectionMode = 1;
    group.selectedIndex = 1;
    group.controlRepresentation = 1;
    if (group.subitems.count != 2 || group.selectedIndex != 1 ||
        group.selectionMode != 1 || group.controlRepresentation != 1 ||
        groupFirst.itemGroup != group || groupSecond.itemGroup != group)
        return 2;
    group.selectionMode = 0;
    group.selectedIndex = -1;
    NSButton *groupButton = [[NSButton alloc] initWithFrame:NSZeroRect];
    groupButton.tag = 1;
    [group _performToolbarGroupAction:groupButton];
    if (group.selectedIndex != 1)
        return 41;
    group.subitems = @[groupSecond];
    if (groupFirst.itemGroup != nil || groupSecond.itemGroup != group ||
        group.selectedIndex != -1)
        return 40;
    NSToolbar *groupToolbar =
        [[NSToolbar alloc] initWithIdentifier:@"group-layout"];
    group.controlRepresentation = 1;
    group.selectedIndex = 0;
    ToolbarGroupDelegate *groupDelegate = [[ToolbarGroupDelegate alloc] init];
    groupDelegate.group = group;
    groupToolbar.delegate = groupDelegate;
    [groupToolbar insertItemWithItemIdentifier:@"group" atIndex:0];
    NSToolbarItem *installedGroup = groupToolbar.items.firstObject;
    group.subitems = @[groupFirst, groupSecond];
    NSView *groupToolbarView = [groupToolbar pearsToolbarView];
    groupToolbarView.frame = NSMakeRect(0.0, 0.0, 180.0, 38.0);
    NSView *groupControl = groupToolbarView.subviews.firstObject;
    if (installedGroup != group || groupControl.subviews.count != 2 ||
        [(NSButton *)groupControl.subviews[0] tag] != 0 ||
        [(NSButton *)groupControl.subviews[1] tag] != 1)
        return 42;
    groupSecond.target = overflowTarget;
    groupSecond.action = @selector(runOverflowAction:);
    [(NSButton *)groupControl.subviews[1] performClick:nil];
    if (group.selectedIndex != 1 || overflowTarget.actionCount != 2)
        return 43;
    [toolbar removeItemWithItemIdentifier:@"back"];
    if (delegate.didRemoveCount != 1 ||
        !delegate.notificationsDescribeExpectedItem)
        return 28;
    if (toolbar.items.count != 1 ||
        ![[toolbar.itemIdentifiers objectAtIndex:0] isEqualToString:@"search"])
        return 3;
    [toolbar removeItemAtIndex:0];
    return toolbar.items.count == 0 && delegate.didRemoveCount == 2 &&
        delegate.notificationsDescribeExpectedItem ? 0 : 4;
}
