// SPDX-License-Identifier: MIT
// Focused NSToolbar insertion ownership and delegate-reentrancy checks.
#import <AppKit/NSToolbar.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>

@interface ToolbarInsertionFixtureDelegate : NSObject <NSToolbarDelegate>
@property (nonatomic, weak) NSToolbar *toolbar;
@property (nonatomic, strong) NSToolbarItem *sharedItem;
@property (nonatomic) BOOL insertingRecursively;
@property (nonatomic) NSUInteger factoryCalls;
@property (nonatomic, copy) NSArray *allowedIdentifiers;
@end

@implementation ToolbarInsertionFixtureDelegate
- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar
{
    (void)toolbar;
    return self.allowedIdentifiers;
}
- (BOOL)toolbar:(NSToolbar *)toolbar itemIdentifier:(NSString *)identifier
    canBeInsertedAtIndex:(NSInteger)index
{
    (void)index;
    if ([identifier isEqualToString:@"outer"] && !self.insertingRecursively) {
        self.insertingRecursively = YES;
        [toolbar insertItemWithItemIdentifier:identifier atIndex:0];
    }
    return YES;
}
- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar
    itemForItemIdentifier:(NSString *)identifier
    willBeInsertedIntoToolbar:(BOOL)flag
{
    (void)toolbar;
    (void)flag;
    self.factoryCalls++;
    if ([identifier isEqualToString:@"foreign"])
        return self.sharedItem;
    return [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
}
@end

@interface ToolbarValidationFixtureTarget : NSObject
@property (nonatomic, weak) NSToolbar *toolbar;
@property (nonatomic) NSUInteger validationCalls;
@property (nonatomic) BOOL removesItemDuringValidation;
@end

@implementation ToolbarValidationFixtureTarget
- (BOOL)validateToolbarItem:(NSToolbarItem *)item
{
    self.validationCalls++;
    if (self.removesItemDuringValidation) {
        self.removesItemDuringValidation = NO;
        [self.toolbar validateVisibleItems];
        [self.toolbar removeItemWithItemIdentifier:item.itemIdentifier];
    }
    return NO;
}
@end

int main(void)
{
    NSToolbar *owner = [[NSToolbar alloc] initWithIdentifier:@"owner"];
    [owner insertItemWithItemIdentifier:@"foreign" atIndex:0];
    NSToolbarItem *ownedItem = owner.items.firstObject;

    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"insertion"];
    ToolbarInsertionFixtureDelegate *delegate =
        [[ToolbarInsertionFixtureDelegate alloc] init];
    delegate.sharedItem = ownedItem;
    delegate.allowedIdentifiers = @[@"foreign", @"outer"];
    toolbar.delegate = delegate;
    [toolbar insertItemWithItemIdentifier:@"foreign" atIndex:0];
    if (toolbar.items.count != 0 || ownedItem.toolbar != owner ||
        delegate.factoryCalls != 1)
        return 1;

    [toolbar insertItemWithItemIdentifier:@"outer" atIndex:99];
    if (toolbar.items.count != 1 ||
        ![toolbar.itemIdentifiers.firstObject isEqualToString:@"outer"] ||
        [(NSToolbarItem *)toolbar.items.firstObject toolbar] != toolbar)
        return 2;

    [toolbar insertItemWithItemIdentifier:@"outer" atIndex:0];
    if (toolbar.items.count != 1)
        return 3;

    [toolbar insertItemWithItemIdentifier:@"not-allowed" atIndex:1];
    if (toolbar.items.count != 1)
        return 4;
    delegate.allowedIdentifiers = @[@"outer", @"outer-2", @42];
    [toolbar insertItemWithItemIdentifier:@"outer-2" atIndex:1];
    if (toolbar.items.count != 1)
        return 5;

    NSToolbar *validationToolbar =
        [[NSToolbar alloc] initWithIdentifier:@"validation"];
    ToolbarValidationFixtureTarget *validationTarget =
        [[ToolbarValidationFixtureTarget alloc] init];
    validationTarget.toolbar = validationToolbar;
    validationTarget.removesItemDuringValidation = YES;
    [validationToolbar insertItemWithItemIdentifier:@"validate-me" atIndex:0];
    NSToolbarItem *validationItem = validationToolbar.items.firstObject;
    validationItem.target = validationTarget;
    [validationToolbar validateVisibleItems];
    if (validationTarget.validationCalls != 1 ||
        validationToolbar.items.count != 0 || validationItem.toolbar != nil)
        return 6;
    [validationToolbar validateVisibleItems];
    if (validationTarget.validationCalls != 1)
        return 7;
    return 0;
}
