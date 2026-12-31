// SPDX-License-Identifier: MIT
// Cross-link coverage for menu commands, validation, navigation data, and windows.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenuView.h>
#import <AppKit/NSMenuWindowManager.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSEvent.h>

@interface NSMenuKeyboardOpsTarget : NSObject
@property (nonatomic) NSInteger actions;
- (void)activate:(id)sender;
- (BOOL)validateMenuItem:(NSMenuItem *)item;
@end

@implementation NSMenuKeyboardOpsTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.actions++;
}
- (BOOL)validateMenuItem:(NSMenuItem *)item
{
    return ![item.title isEqualToString:@"Disabled by validation"];
}
@end

@interface NSMenuKeyboardOpsEvent : NSObject
@property (nonatomic) NSUInteger type;
@property (nonatomic) unsigned long long modifierFlags;
@property (nonatomic, copy) NSString *charactersIgnoringModifiers;
@end

@implementation NSMenuKeyboardOpsEvent
@end

@interface NSMenuKeyboardOpsDelegate : NSObject <NSMenuDelegate>
@property (nonatomic) NSInteger updateCount;
- (void)menuNeedsUpdate:(NSMenu *)menu;
- (signed char)menu:(NSMenu *)menu updateItem:(NSMenuItem *)item
            atIndex:(NSInteger)index shouldCancel:(signed char)shouldCancel;
@end

@implementation NSMenuKeyboardOpsDelegate
- (void)menuNeedsUpdate:(NSMenu *)menu { (void)menu; self.updateCount++; }
- (signed char)menu:(NSMenu *)menu updateItem:(NSMenuItem *)item
            atIndex:(NSInteger)index shouldCancel:(signed char)shouldCancel
{
    (void)menu; (void)item; (void)index; (void)shouldCancel;
    return 0;
}
@end

int main(void)
{
    NSMenuKeyboardOpsTarget *target = [[NSMenuKeyboardOpsTarget alloc] init];
    NSMenuKeyboardOpsDelegate *delegate =
        [[NSMenuKeyboardOpsDelegate alloc] init];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Keyboard"];
    menu.delegate = delegate;
    NSMenuItem *disabled = [menu addItemWithTitle:@"Disabled by validation"
        action:@selector(activate:) keyEquivalent:@"k"];
    disabled.target = target;
    NSMenuItem *separator = [NSMenuItem separatorItem];
    [menu addItem:separator];
    NSMenuItem *command = [menu addItemWithTitle:@"Run command"
        action:@selector(activate:) keyEquivalent:@"k"];
    command.target = target;
    command.keyEquivalentModifierMask = NSEventModifierFlagCommand |
        NSEventModifierFlagShift | NSEventModifierFlagOption |
        NSEventModifierFlagControl;
    [menu update];
    if (disabled.enabled || delegate.updateCount == 0 ||
        !separator.separatorItem || !command.enabled)
        return 1;

    NSMenuKeyboardOpsEvent *event = [[NSMenuKeyboardOpsEvent alloc] init];
    event.type = NSEventTypeKeyDown;
    event.modifierFlags = command.keyEquivalentModifierMask;
    event.charactersIgnoringModifiers = @"K";
    if (![menu performKeyEquivalent:event] || target.actions != 1)
        return 2;
    event.modifierFlags |= NSEventModifierFlagCapsLock;
    if (![menu performKeyEquivalent:event] || target.actions != 2)
        return 3;
    event.modifierFlags = NSEventModifierFlagCommand |
        NSEventModifierFlagShift | NSEventModifierFlagOption;
    if ([menu performKeyEquivalent:event] || target.actions != 2)
        return 4;

    NSMenu *submenu = [[NSMenu alloc] initWithTitle:@"Child"];
    NSMenuItem *parent = [menu addItemWithTitle:@"Child"
        action:NULL keyEquivalent:@""];
    parent.submenu = submenu;
    NSMenuItem *child = [submenu addItemWithTitle:@"Child action"
        action:@selector(activate:) keyEquivalent:@""];
    child.target = target;
    if (submenu.supermenu != menu || [submenu indexOfItem:child] != 0)
        return 5;

    NSMenuView *view = [[NSMenuView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 100.0) menu:menu];
    [view menuDidChange];
    if ([view itemAtIndex:2] != command ||
        [view indexOfItemAtPoint:NSMakePoint(10.0, 1.0)] != NSNotFound)
        return 6;

    if (![menu popUpMenuPositioningItem:nil
        atLocation:NSMakePoint(80.0, 180.0) inView:nil])
        return 7;
    NSWindow *menuWindow = NSApp.keyWindow;
    NSEvent *typeAheadEvent = [NSEvent keyEventWithType:NSEventTypeKeyDown
        location:NSZeroPoint modifierFlags:0 timestamp:0.0
        windowNumber:0 context:nil
        characters:@"c" charactersIgnoringModifiers:@"c"
        isARepeat:NO keyCode:8];
    [menuWindow sendEvent:typeAheadEvent];
    if (menu.highlightedItem != parent) {
        [menu cancelTracking];
        return 8;
    }
    NSEvent *rightEvent = [NSEvent keyEventWithType:NSEventTypeKeyDown
        location:NSZeroPoint modifierFlags:0 timestamp:0.0
        windowNumber:0 context:nil
        characters:@"›" charactersIgnoringModifiers:@""
        isARepeat:NO keyCode:124];
    [menuWindow sendEvent:rightEvent];
    if (NSApp.keyWindow == menuWindow) {
        [menu cancelTracking];
        return 9;
    }
    [submenu cancelTracking];
    [menu cancelTracking];

    NSMenuWindowManager *manager = [[NSMenuWindowManager alloc] init];
    manager.frame = NSMakeRect(20.0, 30.0, 220.0, 80.0);
    manager.menuItemsClipRect = NSMakeRect(0.0, 0.0, 220.0, 80.0);
    [manager orderFront];
    [manager invalidate];
    [manager flush];
    [manager orderOut];
    if (!NSEqualRects(manager.frame, NSMakeRect(20.0, 30.0, 220.0, 80.0)))
        return 10;
    return 0;
}
