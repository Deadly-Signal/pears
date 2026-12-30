// SPDX-License-Identifier: MIT
// Exercise menu membership, lookup, dispatch, and enabled-state behavior.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>

static NSInteger actionCount;
@interface MenuActionTarget : NSObject
- (void)openDocument:(id)sender;
@end
@implementation MenuActionTarget
- (void)openDocument:(id)sender { (void)sender; actionCount++; }
@end

@interface MenuKeyEvent : NSObject
@property (nonatomic) NSEventType type;
@property (nonatomic) unsigned long long modifierFlags;
@property (nonatomic, copy) NSString *charactersIgnoringModifiers;
@end
@implementation MenuKeyEvent
@end

int main(void)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"File"];
    MenuActionTarget *target = [[MenuActionTarget alloc] init];
    NSMenuItem *open = [menu addItemWithTitle:@"Open"
                                        action:@selector(openDocument:)
                                 keyEquivalent:@"o"];
    NSMenuItem *close = [[NSMenuItem alloc] initWithTitle:@"Close"
                                                   action:NULL
                                            keyEquivalent:@"w"];
    [menu insertItem:close atIndex:0];
    open.target = target;
    [open setAction:@selector(openDocument:)];
    open.tag = 42;
    NSObject *represented = [[NSObject alloc] init];
    [open setRepresentedObject:represented];
    NSMenu *recent = [[NSMenu alloc] initWithTitle:@"Recent"];
    open.submenu = recent;
    [menu update];
    if (menu.numberOfItems != 2 || [menu itemAtIndex:0] != close ||
        [menu itemAtIndex:1] != open || open.menu != menu ||
        [menu indexOfItem:open] != 1 || [menu indexOfItemWithTag:42] != 1 ||
        [menu indexOfItemWithRepresentedObject:represented] != 1 ||
        [menu indexOfItemWithSubmenu:recent] != 1 || !open.hasSubmenu ||
        [menu indexOfItemWithTitle:@"Open"] != 1 ||
        [menu itemWithTitle:@"Close"] != close ||
        [menu indexOfItemWithTarget:target
                          andAction:@selector(openDocument:)] != 1 ||
        open.representedObject != represented ||
        ![menu.title isEqualToString:@"File"] ||
        ![open.title isEqualToString:@"Open"] ||
        ![open.keyEquivalent isEqualToString:@"o"] ||
        open.action != @selector(openDocument:) || !open.enabled)
        return 1;

    [menu performActionForItemAtIndex:1];
    if (actionCount != 1 || ![menu performKeyEquivalent:@"o"] ||
        actionCount != 2 || [menu performKeyEquivalent:@"missing"])
        return 5;

    open.keyEquivalentModifierMask = NSEventModifierFlagCommand |
                                     NSEventModifierFlagShift;
    if (open.keyEquivalentModifierMask != (NSEventModifierFlagCommand |
                                           NSEventModifierFlagShift))
        return 8;
    MenuKeyEvent *keyEvent = [[MenuKeyEvent alloc] init];
    keyEvent.type = NSEventTypeKeyDown;
    keyEvent.charactersIgnoringModifiers = @"o";
    keyEvent.modifierFlags = NSEventModifierFlagCommand;
    if ([menu performKeyEquivalent:keyEvent] || actionCount != 2)
        return 9;
    keyEvent.modifierFlags |= NSEventModifierFlagShift;
    if (![menu performKeyEquivalent:keyEvent] || actionCount != 3)
        return 10;
    keyEvent.type = NSEventTypeKeyUp;
    if ([menu performKeyEquivalent:keyEvent] || actionCount != 3)
        return 11;

    open.enabled = NO;
    open.title = @"Open…";
    open.keyEquivalent = @"O";
    if (open.enabled || ![open.title isEqualToString:@"Open…"] ||
        ![open.keyEquivalent isEqualToString:@"O"])
        return 2;
    [menu performActionForItemAtIndex:1];
    if (actionCount != 3)
        return 7;

    [menu removeItem:close];
    if (menu.numberOfItems != 1 || close.menu != nil)
        return 3;
    [menu removeItemAtIndex:0];
    if (menu.numberOfItems != 0 || open.menu != nil)
        return 6;
    [menu removeAllItems];
    return menu.numberOfItems == 0 && open.menu == nil ? 0 : 4;
}
