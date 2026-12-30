// SPDX-License-Identifier: MIT
// Focused regression checks for menu removal and highlighted-item lifecycle.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>

@interface NSMenuTestTarget : NSObject
@property (nonatomic) NSInteger invocationCount;
- (void)runMenuAction:(id)sender;
@end

@implementation NSMenuTestTarget
- (void)runMenuAction:(id)sender
{
    (void)sender;
    self.invocationCount++;
}
@end

@interface NSMenuTestKeyEvent : NSObject
@property (nonatomic) NSUInteger type;
@property (nonatomic) unsigned long long modifierFlags;
@property (nonatomic, copy) NSString *charactersIgnoringModifiers;
@end

@implementation NSMenuTestKeyEvent
@end

int main(void)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Removal"];
    NSMenuItem *first = [[NSMenuItem alloc] initWithTitle:@"First"
        action:NULL keyEquivalent:@""];
    NSMenuItem *second = [[NSMenuItem alloc] initWithTitle:@"Second"
        action:NULL keyEquivalent:@""];
    [menu addItem:first];
    [menu addItem:second];
    [menu highlightItem:second];
    [menu removeItem:second];
    if (menu.highlightedItem != nil || second.menu != nil ||
        menu.numberOfItems != 1)
        return 1;

    [menu highlightItem:first];
    [menu removeAllItems];
    if (menu.highlightedItem != nil || first.menu != nil ||
        menu.numberOfItems != 0)
        return 2;

    menu.minimumWidth = 180.0;
    if (menu.minimumWidth != 180.0)
        return 4;
    menu.minimumWidth = -10.0;
    if (menu.minimumWidth != 0.0)
        return 5;
    menu.minimumWidth = __builtin_inf();
    if (menu.minimumWidth != 0.0)
        return 6;
    menu.minimumWidth = __builtin_nan("");
    if (menu.minimumWidth != 0.0)
        return 7;

    NSMenu *shortcutMenu = [[NSMenu alloc] initWithTitle:@"Shortcuts"];
    NSMenuItem *disabled = [[NSMenuItem alloc] initWithTitle:@"Unavailable"
        action:@selector(runMenuAction:) keyEquivalent:@"k"];
    NSMenuItem *enabled = [[NSMenuItem alloc] initWithTitle:@"Available"
        action:@selector(runMenuAction:) keyEquivalent:@"k"];
    NSMenuTestTarget *target = [[NSMenuTestTarget alloc] init];
    disabled.keyEquivalentModifierMask = 1ULL << 20;
    enabled.keyEquivalentModifierMask = 1ULL << 20;
    disabled.target = target;
    enabled.target = target;
    [disabled setEnabled:NO];
    [shortcutMenu addItem:disabled];
    [shortcutMenu addItem:enabled];
    NSMenuTestKeyEvent *event = [[NSMenuTestKeyEvent alloc] init];
    event.type = 10;
    event.modifierFlags = 1ULL << 20;
    event.charactersIgnoringModifiers = @"k";
    if (![shortcutMenu performKeyEquivalent:event] ||
        target.invocationCount != 1)
        return 3;
    return 0;
}
