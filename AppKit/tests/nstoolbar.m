// SPDX-License-Identifier: MIT
// Focused NSToolbar insertion ownership and delegate-reentrancy checks.
#import <AppKit/NSToolbar.h>
#import <Foundation/NSArray.h>

@interface ToolbarInsertionFixtureDelegate : NSObject <NSToolbarDelegate>
@property (nonatomic, weak) NSToolbar *toolbar;
@property (nonatomic, strong) NSToolbarItem *sharedItem;
@property (nonatomic) BOOL insertingRecursively;
@property (nonatomic) NSUInteger factoryCalls;
@end

@implementation ToolbarInsertionFixtureDelegate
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

int main(void)
{
    NSToolbar *owner = [[NSToolbar alloc] initWithIdentifier:@"owner"];
    [owner insertItemWithItemIdentifier:@"foreign" atIndex:0];
    NSToolbarItem *ownedItem = owner.items.firstObject;

    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"insertion"];
    ToolbarInsertionFixtureDelegate *delegate =
        [[ToolbarInsertionFixtureDelegate alloc] init];
    delegate.sharedItem = ownedItem;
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
    return toolbar.items.count == 1 ? 0 : 3;
}
