// SPDX-License-Identifier: MIT
// Exercise menu membership, lookup, dispatch, and enabled-state behavior.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSDate.h>

@interface NSEvent (PearsMenuPointerFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end

static NSInteger actionCount;
@interface MenuActionTarget : NSObject
- (void)openDocument:(id)sender;
- (BOOL)validateMenuItem:(NSMenuItem *)item;
@end
@implementation MenuActionTarget
- (void)openDocument:(id)sender { (void)sender; actionCount++; }
- (BOOL)validateMenuItem:(NSMenuItem *)item { return item.tag != 99; }
@end

@interface MenuResponderTarget : NSResponder
- (void)openDocument:(id)sender;
@end
@implementation MenuResponderTarget
- (void)openDocument:(id)sender { (void)sender; actionCount++; }
@end

@interface MenuWindowFixture : NSWindow
@property (nonatomic, strong) NSResponder *fixtureFirstResponder;
@end
@implementation MenuWindowFixture
- (NSResponder *)firstResponder
{
    return self.fixtureFirstResponder ?: [super firstResponder];
}
@end

@interface MenuApplicationFixture : NSApplication
@property (nonatomic, strong) NSWindow *fixtureKeyWindow;
@end
@implementation MenuApplicationFixture
- (NSWindow *)keyWindow { return self.fixtureKeyWindow; }
@end

@interface MenuDelegateFixture : NSObject <NSMenuDelegate> {
@public
    NSInteger needsUpdateCount;
    NSInteger updateItemCount;
    MenuActionTarget *keyTarget;
}
@end
@implementation MenuDelegateFixture
- (void)menuNeedsUpdate:(NSMenu *)menu
{
    (void)menu;
    needsUpdateCount++;
}
- (signed char)menu:(NSMenu *)menu updateItem:(NSMenuItem *)item
            atIndex:(NSInteger)index shouldCancel:(signed char)shouldCancel
{
    (void)menu;
    (void)item;
    (void)index;
    updateItemCount++;
    return shouldCancel;
}
- (signed char)menuHasKeyEquivalent:(NSString *)keyEquivalent
                           forEvent:(id)event
                             target:(id *)target
                             action:(SEL *)action
{
    (void)event;
    if (![keyEquivalent isEqualToString:@"x"] || keyTarget == nil)
        return 0;
    *target = keyTarget;
    *action = @selector(openDocument:);
    return 1;
}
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
    NSMenuItem *separator = [NSMenuItem separatorItem];
    NSMenu *separatorSource = [[NSMenu alloc] initWithTitle:@"Source"];
    NSMenu *separatorDestination = [[NSMenu alloc] initWithTitle:@"Destination"];
    if (!separator.separatorItem || separator.enabled || separator.action != NULL ||
        [separator.title length] != 0)
        return 20;
    [separatorSource addItem:separator];
    [separatorSource addItem:separator];
    if (separatorSource.numberOfItems != 1 || separator.menu != separatorSource)
        return 21;
    [separatorDestination insertItem:separator atIndex:0];
    if (separatorSource.numberOfItems != 0 ||
        separatorDestination.numberOfItems != 1 ||
        separator.menu != separatorDestination)
        return 22;
    [separatorSource removeItem:separator];
    if (separatorDestination.numberOfItems != 1 ||
        separator.menu != separatorDestination)
        return 23;
    [separatorDestination removeItem:separator];
    if (separatorDestination.numberOfItems != 0 || separator.menu != nil)
        return 24;

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"File"];
    MenuActionTarget *target = [[MenuActionTarget alloc] init];
    MenuDelegateFixture *delegate = [[MenuDelegateFixture alloc] init];
    menu.delegate = delegate;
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
    if (delegate->needsUpdateCount != 1 || delegate->updateItemCount != 2 ||
        menu.delegate != delegate || !menu.autoenablesItems)
        return 12;

    open.hidden = YES;
    if ([menu indexOfItemWithTitle:@"Open"] != -1 ||
        [menu performKeyEquivalent:@"o"])
        return 16;
    [menu performActionForItemAtIndex:1];
    if (actionCount != 0)
        return 17;
    open.allowsKeyEquivalentWhenHidden = 1;
    [menu performActionForItemAtIndex:1];
    if (!open.allowsKeyEquivalentWhenHidden || actionCount != 0 ||
        ![menu performKeyEquivalent:@"o"] || actionCount != 1)
        return 27;
    open.allowsKeyEquivalentWhenHidden = 0;
    if (open.allowsKeyEquivalentWhenHidden ||
        [menu performKeyEquivalent:@"o"] || actionCount != 1)
        return 28;
    open.hidden = NO;
    open.alternate = YES;
    open.indentationLevel = 3;
    open.state = -1;
    open.hiddenInRepresentation = YES;
    if (!open.alternate || open.indentationLevel != 3 || open.state != -1 ||
        !open.hiddenInRepresentation)
        return 18;
    open.alternate = NO;
    open.state = 1;
    if (open.state != 1)
        return 19;

    [menu performActionForItemAtIndex:1];
    if (actionCount != 2 || ![menu performKeyEquivalent:@"o"] ||
        actionCount != 3 || [menu performKeyEquivalent:@"missing"])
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
    if ([menu performKeyEquivalent:keyEvent] || actionCount != 3)
        return 9;
    keyEvent.modifierFlags |= NSEventModifierFlagShift;
    if (![menu performKeyEquivalent:keyEvent] || actionCount != 4)
        return 10;
    keyEvent.type = NSEventTypeKeyUp;
    if ([menu performKeyEquivalent:keyEvent] || actionCount != 4)
        return 11;

    keyEvent.type = NSEventTypeKeyDown;
    keyEvent.charactersIgnoringModifiers = @"x";
    delegate->keyTarget = target;
    if (![menu performKeyEquivalent:keyEvent] || actionCount != 5)
        return 13;
    open.tag = 99;
    [menu update];
    if (open.enabled || delegate->needsUpdateCount != 2 ||
        delegate->updateItemCount != 4)
        return 14;
    menu.autoenablesItems = 0;
    open.enabled = YES;
    [menu update];
    if (!open.enabled)
        return 15;

    open.enabled = NO;
    open.title = @"Open…";
    open.keyEquivalent = @"O";
    if (open.enabled || ![open.title isEqualToString:@"Open…"] ||
        ![open.keyEquivalent isEqualToString:@"O"])
        return 2;
    [menu performActionForItemAtIndex:1];
    if (actionCount != 5)
        return 7;

    open.enabled = YES;
    NSApplication *savedApplication = NSApp;
    NSApplication *menuApplication = [NSApplication sharedApplication];
    NSWindow *previousKeyWindow = menuApplication.keyWindow;
    if (![menu popUpMenuPositioningItem:open atLocation:NSMakePoint(12, 24)
                                 inView:nil] || menu.highlightedItem != open)
        return 25;
    NSWindow *menuWindow = menuApplication.keyWindow;
    if (menuWindow == nil || !menuWindow.isVisible || menuWindow == previousKeyWindow)
        return 32;
    open.submenu = nil;
    NSPoint openItemLocation = NSMakePoint(40.0,
        NSHeight(menuWindow.contentView.bounds) - 45.0);
    NSEvent *mouseDown = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown
        keyCode:0 location:openItemLocation button:0];
    NSEvent *mouseUp = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseUp
        keyCode:0 location:openItemLocation button:0];
    [menuWindow sendEvent:mouseDown];
    [menuWindow sendEvent:mouseUp];
    if (actionCount != 6 || menu.highlightedItem != nil ||
        (previousKeyWindow != nil && menuApplication.keyWindow != previousKeyWindow))
        return 33;
    open.submenu = recent;
    if (![menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(12, 24)
                                 inView:nil])
        return 34;
    menuWindow = menuApplication.keyWindow;
    openItemLocation = NSMakePoint(40.0,
        NSHeight(menuWindow.contentView.bounds) - 45.0);
    NSEvent *hover = [[NSEvent alloc] initPearsWithType:NSEventTypeMouseMoved
        keyCode:0 location:openItemLocation button:0];
    [menuWindow sendEvent:hover];
    if (menu.highlightedItem != open || menuApplication.keyWindow != menuWindow)
        return 35;
    [menu cancelTracking];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.35]];
    if (menu.highlightedItem != nil || menuApplication.keyWindow != previousKeyWindow)
        return 36;
    NSApp = savedApplication;
    [menu highlightItem:open];
    if (menu.highlightedItem != open)
        return 29;
    NSMenu *foreignMenu = [[NSMenu alloc] initWithTitle:@"Foreign"];
    NSMenuItem *foreignItem = [foreignMenu addItemWithTitle:@"Other"
                                                      action:NULL
                                               keyEquivalent:@""];
    [menu highlightItem:foreignItem];
    if (menu.highlightedItem != open)
        return 30;
    [menu cancelTracking];
    if (menu.highlightedItem != nil)
        return 26;

    NSApplication *previousApplication = NSApp;
    MenuApplicationFixture *application = [[MenuApplicationFixture alloc] init];
    MenuWindowFixture *window = [[MenuWindowFixture alloc] init];
    MenuResponderTarget *responder = [[MenuResponderTarget alloc] init];
    application.fixtureKeyWindow = window;
    window.fixtureFirstResponder = responder;
    responder.nextResponder = window;
    window.nextResponder = application;
    NSApp = application;
    id explicitTarget = open.target;
    open.target = nil;
    [menu performActionForItemAtIndex:1];
    BOOL resolvedThroughResponderChain = actionCount == 7;
    open.target = explicitTarget;
    NSApp = previousApplication;
    if (!resolvedThroughResponderChain)
        return 31;

    [menu removeItem:close];
    if (menu.numberOfItems != 1 || close.menu != nil)
        return 3;
    [menu removeItemAtIndex:0];
    if (menu.numberOfItems != 0 || open.menu != nil)
        return 6;
    [menu removeAllItems];
    return menu.numberOfItems == 0 && open.menu == nil ? 0 : 4;
}
