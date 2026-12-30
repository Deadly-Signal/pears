// SPDX-License-Identifier: MIT
// Exercise menu membership, lookup, dispatch, and enabled-state behavior.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>

#import <AppKit/NSView.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSScreen.h>

@interface NSMenuItem (MenuFixtureParentItem)
- (NSMenuItem *)parentItem;
@end
#import <Foundation/NSArray.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSAttributedString.h>

@interface NSEvent (PearsMenuPointerFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end

@interface NSView (PearsMenuPointerExitFixture)
- (void)mouseExited:(NSEvent *)event;
- (NSArray *)rowItems;
- (NSArray *)rowFrames;
@end

static void sendMenuKey(NSWindow *window, unsigned short keyCode)
{
    NSEvent *event = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
        keyCode:keyCode location:NSZeroPoint button:0];
    [window sendEvent:event];
}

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
    NSInteger requestedItemCount;
    NSInteger countQueryCount;
    NSInteger cancelAtIndex;
    MenuActionTarget *keyTarget;
    NSMenu *reentrantMenu;
    BOOL reenterUpdate;
    NSMenuItem *itemToRemoveDuringUpdate;
}
@end
@implementation MenuDelegateFixture
- (void)menuNeedsUpdate:(NSMenu *)menu
{
    (void)menu;
    needsUpdateCount++;
    if (reenterUpdate) {
        reenterUpdate = NO;
        [reentrantMenu update];
    }
}
- (signed char)menu:(NSMenu *)menu updateItem:(NSMenuItem *)item
             atIndex:(NSInteger)index shouldCancel:(signed char)shouldCancel
{
    (void)menu;
    (void)item;
    updateItemCount++;
    if (item == itemToRemoveDuringUpdate) {
        itemToRemoveDuringUpdate = nil;
        [menu removeItem:item];
    }
    return shouldCancel || (cancelAtIndex >= 0 && index == cancelAtIndex);
}
- (NSInteger)numberOfItemsInMenu:(NSMenu *)menu
{
    (void)menu;
    countQueryCount++;
    return requestedItemCount;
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

@interface MenuMutatingTitleItem : NSMenuItem
@property (nonatomic, weak) NSMenu *ownerMenu;
@property (nonatomic) BOOL removesOnNextTitleRead;
@end

@implementation MenuMutatingTitleItem
- (NSString *)title
{
    NSString *title = [super title];
    if (self.removesOnNextTitleRead) {
        self.removesOnNextTitleRead = NO;
        [self.ownerMenu removeItem:self];
    }
    return title;
}
@end

int main(void)
{
    NSMenuItem *separator = [NSMenuItem separatorItem];
    NSMenuItem *attributedItem = [[NSMenuItem alloc] initWithTitle:@"Styled"
        action:NULL keyEquivalent:@""];
    NSView *customItemView = [[NSView alloc] initWithFrame:NSZeroRect];
    attributedItem.view = customItemView;
    if (attributedItem.view != customItemView)
        return 77;
    attributedItem.view = nil;
    if (attributedItem.view != nil)
        return 78;
    NSMutableAttributedString *mutableAttributedTitle =
        [[NSMutableAttributedString alloc] initWithString:@"Styled title"];
    attributedItem.attributedTitle = mutableAttributedTitle;
    [mutableAttributedTitle.mutableString appendString:@" changed"];
    if (![attributedItem.attributedTitle.string isEqualToString:@"Styled title"])
        return 69;
    attributedItem.attributedTitle = nil;
    if (attributedItem.attributedTitle != nil)
        return 70;

    NSImage *baseImage = [[NSImage alloc] initWithSize:NSMakeSize(12.0, 12.0)];
    NSImage *onImage = [[NSImage alloc] initWithSize:NSMakeSize(10.0, 10.0)];
    NSImage *offImage = [[NSImage alloc] initWithSize:NSMakeSize(8.0, 8.0)];
    NSImage *mixedImage = [[NSImage alloc] initWithSize:NSMakeSize(6.0, 6.0)];
    attributedItem.image = baseImage;
    attributedItem.onStateImage = onImage;
    attributedItem.offStateImage = offImage;
    attributedItem.mixedStateImage = mixedImage;
    if (attributedItem.image != baseImage || attributedItem.onStateImage != onImage ||
        attributedItem.offStateImage != offImage ||
        attributedItem.mixedStateImage != mixedImage)
        return 90;
    attributedItem.state = -1;
    if (attributedItem.state != -1 || attributedItem.mixedStateImage != mixedImage)
        return 91;
    attributedItem.mixedStateImage = nil;
    attributedItem.image = nil;
    attributedItem.onStateImage = nil;
    attributedItem.offStateImage = nil;
    if (attributedItem.image != nil || attributedItem.onStateImage != nil ||
        attributedItem.offStateImage != nil || attributedItem.mixedStateImage != nil)
        return 92;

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

    NSMenu *moveMenu = [[NSMenu alloc] initWithTitle:@"Move"];
    NSMenuItem *moveFirst = [moveMenu addItemWithTitle:@"First"
        action:NULL keyEquivalent:@""];
    NSMenuItem *moveSecond = [moveMenu addItemWithTitle:@"Second"
        action:NULL keyEquivalent:@""];
    NSMenuItem *moveThird = [moveMenu addItemWithTitle:@"Third"
        action:NULL keyEquivalent:@""];
    [moveMenu insertItem:moveFirst atIndex:moveMenu.numberOfItems];
    if (moveMenu.numberOfItems != 3 ||
        [moveMenu itemAtIndex:0] != moveSecond ||
        [moveMenu itemAtIndex:1] != moveThird ||
        [moveMenu itemAtIndex:2] != moveFirst || moveFirst.menu != moveMenu)
        return 71;
    [moveMenu insertItem:moveSecond atIndex:moveMenu.numberOfItems];
    if ([moveMenu itemAtIndex:0] != moveThird ||
        [moveMenu itemAtIndex:1] != moveFirst ||
        [moveMenu itemAtIndex:2] != moveSecond)
        return 72;
    [moveMenu insertItem:moveFirst atIndex:-1];
    [moveMenu insertItem:moveFirst atIndex:moveMenu.numberOfItems + 1];
    if (moveMenu.numberOfItems != 3 ||
        [moveMenu itemAtIndex:0] != moveThird ||
        [moveMenu itemAtIndex:1] != moveFirst ||
        [moveMenu itemAtIndex:2] != moveSecond || moveFirst.menu != moveMenu)
        return 73;
    NSMenu *invalidMoveDestination = [[NSMenu alloc] initWithTitle:@"Invalid"];
    [invalidMoveDestination insertItem:moveFirst atIndex:1];
    if (invalidMoveDestination.numberOfItems != 0 ||
        moveMenu.numberOfItems != 3 || moveFirst.menu != moveMenu)
        return 74;

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"File"];
    if (menu.size.width < 144.0 || menu.size.height != 16.0)
        return 87;
    NSMenu *measuredMenu = [[NSMenu alloc] initWithTitle:@"Measured width"];
    [measuredMenu addItemWithTitle:@"iiiiiiiiiiiiiiiiiiii"
        action:NULL keyEquivalent:@""];
    CGFloat narrowGlyphWidth = measuredMenu.size.width;
    [measuredMenu removeAllItems];
    [measuredMenu addItemWithTitle:@"WWWWWWWWWWWWWWWWWWWW"
        action:NULL keyEquivalent:@""];
    CGFloat wideGlyphWidth = measuredMenu.size.width;
    if (wideGlyphWidth <= narrowGlyphWidth || wideGlyphWidth > 420.0)
        return 103;
    [measuredMenu removeAllItems];
    [measuredMenu addItemWithTitle:
        @"WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"
        action:NULL keyEquivalent:@""];
    if (measuredMenu.size.width != 420.0)
        return 104;
    MenuActionTarget *target = [[MenuActionTarget alloc] init];
    MenuDelegateFixture *delegate = [[MenuDelegateFixture alloc] init];
    delegate->cancelAtIndex = -1;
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
    if (menu.size.width < 144.0 || menu.size.height != 66.0)
        return 88;
    menu.minimumWidth = 300.0;
    if (menu.size.width != 300.0)
        return 89;
    menu.minimumWidth = 0.0;
    if (delegate->needsUpdateCount != 1 || delegate->updateItemCount != 2 ||
        delegate->countQueryCount != 1 || menu.delegate != delegate ||
        !menu.autoenablesItems)
        return 12;
    NSMenu *reentrantMenu = [[NSMenu alloc] initWithTitle:@"Reentrant update"];
    MenuDelegateFixture *reentrantDelegate = [[MenuDelegateFixture alloc] init];
    reentrantDelegate->cancelAtIndex = -1;
    reentrantDelegate->reentrantMenu = reentrantMenu;
    reentrantDelegate->reenterUpdate = YES;
    reentrantMenu.delegate = reentrantDelegate;
    [reentrantMenu update];
    if (reentrantDelegate->needsUpdateCount != 1 ||
        reentrantDelegate->countQueryCount != 1)
        return 100;
    NSMenu *mutatingMenu = [[NSMenu alloc] initWithTitle:@"Mutating update"];
    MenuDelegateFixture *mutatingDelegate = [[MenuDelegateFixture alloc] init];
    mutatingDelegate->cancelAtIndex = -1;
    mutatingDelegate->requestedItemCount = 2;
    mutatingMenu.delegate = mutatingDelegate;
    NSMenuItem *removedDuringUpdate = [mutatingMenu addItemWithTitle:@"Removed"
        action:@selector(openDocument:) keyEquivalent:@""];
    removedDuringUpdate.target = target;
    removedDuringUpdate.enabled = NO;
    [mutatingMenu addItemWithTitle:@"Still live" action:NULL keyEquivalent:@""];
    mutatingDelegate->itemToRemoveDuringUpdate = removedDuringUpdate;
    [mutatingMenu update];
    if (mutatingMenu.numberOfItems != 1 ||
        [mutatingMenu itemAtIndex:0].menu != mutatingMenu ||
        removedDuringUpdate.menu != nil || removedDuringUpdate.enabled)
        return 101;
    delegate->requestedItemCount = 1;
    [menu update];
    if (menu.numberOfItems != 1 || [menu itemAtIndex:0] != close ||
        open.menu != nil || delegate->countQueryCount != 2)
        return 79;
    delegate->requestedItemCount = 0;
    [menu update];
    if (menu.numberOfItems != 0 || close.menu != nil)
        return 80;
    delegate->requestedItemCount = 2;
    [menu update];
    NSMenuItem *delegatePlaceholder = [menu itemAtIndex:0];
    if (menu.numberOfItems != 2 || delegatePlaceholder == nil ||
        delegatePlaceholder.menu != menu || delegatePlaceholder.title.length != 0)
        return 81;
    [menu removeAllItems];
    delegate->requestedItemCount = 0;
    NSMenuItem *cancelFirst = [menu addItemWithTitle:@"Cancel"
        action:NULL keyEquivalent:@""];
    [menu addItemWithTitle:@"Not visited" action:NULL keyEquivalent:@""];
    delegate->cancelAtIndex = 0;
    NSInteger updatesBeforeCancel = delegate->updateItemCount;
    [menu update];
    if (delegate->updateItemCount != updatesBeforeCancel + 1 ||
        menu.numberOfItems != 2 || [menu itemAtIndex:0] != cancelFirst)
        return 82;
    delegate->cancelAtIndex = -1;
    [menu removeAllItems];
    [menu addItemWithTitle:@"Close" action:NULL keyEquivalent:@""];
    open = [menu addItemWithTitle:@"Open" action:@selector(openDocument:)
                    keyEquivalent:@"o"];
    open.target = target;
    menu.minimumWidth = 260.0;
    if (menu.minimumWidth != 260.0)
        return 75;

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
    open.indentationLevel = 99;
    if (open.indentationLevel != 15)
        return 79;
    open.indentationLevel = -4;
    if (open.indentationLevel != 0)
        return 80;
    open.alternate = NO;
    open.state = 1;
    if (open.state != 1)
        return 19;
    open.state = 0;
    if (open.state != 0)
        return 81;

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

    NSMenu *caseEquivalentMenu = [[NSMenu alloc] initWithTitle:@"Case equivalent"];
    NSMenuItem *shiftedEquivalent = [caseEquivalentMenu addItemWithTitle:@"Save"
        action:@selector(openDocument:) keyEquivalent:@"S"];
    shiftedEquivalent.target = target;
    shiftedEquivalent.keyEquivalentModifierMask =
        NSEventModifierFlagCommand | NSEventModifierFlagShift;
    keyEvent.type = NSEventTypeKeyDown;
    keyEvent.charactersIgnoringModifiers = @"s";
    keyEvent.modifierFlags = NSEventModifierFlagCommand |
                             NSEventModifierFlagShift;
    if (![caseEquivalentMenu performKeyEquivalent:keyEvent] || actionCount != 5)
        return 102;
    actionCount = 4;

    keyEvent.type = NSEventTypeKeyDown;
    keyEvent.charactersIgnoringModifiers = @"x";
    delegate->keyTarget = target;
    if (![menu performKeyEquivalent:keyEvent] || actionCount != 5)
        return 13;
    NSMenu *shortcutSubmenu = [[NSMenu alloc] initWithTitle:@"Shortcuts"];
    NSMenuItem *nestedShortcut = [shortcutSubmenu addItemWithTitle:@"Nested"
        action:@selector(openDocument:) keyEquivalent:@"x"];
    nestedShortcut.target = target;
    NSMenuItem *shortcutParent = [menu addItemWithTitle:@"Shortcuts"
        action:NULL keyEquivalent:@""];
    shortcutParent.submenu = shortcutSubmenu;
    if (![menu performKeyEquivalent:keyEvent] || actionCount != 6)
        return 68;
    [menu removeItem:shortcutParent];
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

    NSMenu *enableTree = [[NSMenu alloc] initWithTitle:@"Enable tree"];
    NSMenu *enableChild = [[NSMenu alloc] initWithTitle:@"Enable child"];
    NSMenu *enableGrandchild = [[NSMenu alloc] initWithTitle:@"Enable grandchild"];
    NSMenuItem *enableRoot = [enableTree addItemWithTitle:@"Child"
        action:NULL keyEquivalent:@""];
    NSMenuItem *enableLeaf = [enableChild addItemWithTitle:@"Leaf"
        action:@selector(openDocument:) keyEquivalent:@""];
    NSMenuItem *enableGrandchildItem = [enableChild addItemWithTitle:@"More"
        action:NULL keyEquivalent:@""];
    NSMenuItem *enableGrandchildLeaf = [enableGrandchild addItemWithTitle:@"Deep"
        action:@selector(openDocument:) keyEquivalent:@""];
    enableLeaf.target = target;
    enableLeaf.tag = 99;
    enableGrandchildLeaf.target = target;
    enableGrandchildLeaf.tag = 99;
    enableRoot.submenu = enableChild;
    enableGrandchildItem.submenu = enableGrandchild;
    if (enableLeaf.parentItem != enableRoot ||
        enableGrandchildLeaf.parentItem != enableGrandchildItem ||
        enableRoot.parentItem != nil)
        return 98;
    if (enableLeaf.hiddenOrHasHiddenAncestor ||
        enableGrandchildLeaf.hiddenOrHasHiddenAncestor)
        return 95;
    enableRoot.hidden = YES;
    if (!enableLeaf.hiddenOrHasHiddenAncestor ||
        !enableGrandchildLeaf.hiddenOrHasHiddenAncestor ||
        enableRoot.hiddenOrHasHiddenAncestor)
        return 96;
    enableRoot.hidden = NO;
    if (enableLeaf.hiddenOrHasHiddenAncestor ||
        enableGrandchildLeaf.hiddenOrHasHiddenAncestor)
        return 97;
    enableLeaf.hidden = YES;
    if (!enableLeaf.hiddenOrHasHiddenAncestor ||
        enableGrandchildLeaf.hiddenOrHasHiddenAncestor)
        return 98;
    enableLeaf.hidden = NO;
    if (enableLeaf.hiddenOrHasHiddenAncestor)
        return 99;
    enableLeaf.enabled = YES;
    enableGrandchildLeaf.enabled = YES;
    [enableTree update];
    if (enableLeaf.enabled || enableGrandchildLeaf.enabled ||
        enableChild.supermenu != enableTree ||
        enableGrandchild.supermenu != enableChild)
        return 83;
    enableTree.autoenablesItems = 0;
    enableLeaf.enabled = YES;
    enableGrandchildLeaf.enabled = YES;
    [enableTree update];
    if (!enableLeaf.enabled || !enableGrandchildLeaf.enabled)
        return 84;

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
    NSRect visibleFrame = [NSScreen mainScreen].visibleFrame;
    NSPoint requestedMenuAnchor = NSMakePoint(NSMidX(visibleFrame),
                                               NSMidY(visibleFrame));
    if (![menu popUpMenuPositioningItem:open atLocation:requestedMenuAnchor
                                 inView:nil] || menu.highlightedItem != open)
        return 25;
    NSWindow *menuWindow = menuApplication.keyWindow;
    if (menuWindow == nil || !menuWindow.isVisible || menuWindow == previousKeyWindow)
        return 32;
    NSView *menuTrackingView = menuWindow.contentView;
    if (NSWidth(menuTrackingView.bounds) < 260.0)
        return 76;
    NSMenuItem *liveInserted = [[NSMenuItem alloc] initWithTitle:@"Live insertion"
        action:NULL keyEquivalent:@""];
    [menu insertItem:liveInserted atIndex:1];
    if (menuTrackingView.bounds.size.height != menu.size.height ||
        [[menuTrackingView rowItems] indexOfObjectIdenticalTo:liveInserted] == NSNotFound)
        return 93;
    [menu removeItem:liveInserted];
    if (menuTrackingView.bounds.size.height != menu.size.height ||
        [[menuTrackingView rowItems] indexOfObjectIdenticalTo:liveInserted] != NSNotFound)
        return 94;
    NSUInteger openRowIndex =
        [[menuTrackingView rowItems] indexOfObjectIdenticalTo:open];
    if (openRowIndex == NSNotFound)
        return 63;
    NSRect openRow = [[[menuTrackingView rowFrames] objectAtIndex:openRowIndex]
        rectValue];
    NSPoint rowCenterInWindow = [menuTrackingView convertPoint:
        NSMakePoint(NSMidX(openRow), NSMidY(openRow)) toView:nil];
    NSPoint rowCenterOnScreen =
        [menuWindow convertPointToScreen:rowCenterInWindow];
    if (rowCenterOnScreen.y < visibleFrame.origin.y ||
        rowCenterOnScreen.y > visibleFrame.origin.y + visibleFrame.size.height ||
        rowCenterOnScreen.y < requestedMenuAnchor.y - 1.0 ||
        rowCenterOnScreen.y > requestedMenuAnchor.y + 1.0)
        return 64;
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
    if (![menu popUpMenuPositioningItem:open atLocation:requestedMenuAnchor
                                 inView:nil])
        return 65;
    menuWindow = menuApplication.keyWindow;
    menuTrackingView = menuWindow.contentView;
    openRowIndex = [[menuTrackingView rowItems] indexOfObjectIdenticalTo:open];
    if (openRowIndex == NSNotFound)
        return 66;
    openRow = [[[menuTrackingView rowFrames] objectAtIndex:openRowIndex] rectValue];
    openItemLocation = [menuTrackingView convertPoint:
        NSMakePoint(NSMidX(openRow), NSMidY(openRow)) toView:nil];
    mouseDown = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown
        keyCode:0 location:openItemLocation button:0];
    mouseUp = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseUp
        keyCode:0 location:openItemLocation button:0];
    NSInteger actionCountBeforeRemoval = actionCount;
    [menu removeItem:open];
    [menuWindow sendEvent:mouseDown];
    [menuWindow sendEvent:mouseUp];
    if (actionCount != actionCountBeforeRemoval || menu.highlightedItem != nil)
        return 67;
    [menu insertItem:open atIndex:1];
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
    [recent addItemWithTitle:@"Recent document" action:NULL keyEquivalent:@""];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.35]];
    if (recent.highlightedItem != nil || menuApplication.keyWindow == menuWindow)
        return 85;
    [menu highlightItem:nil];
    if (recent.highlightedItem != nil || menuApplication.keyWindow != menuWindow)
        return 86;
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

    NSApp = menuApplication;
    NSMenu *keyboardMenu = [[NSMenu alloc] initWithTitle:@"Keyboard" ];
    NSMenuItem *runItem = [keyboardMenu addItemWithTitle:@"Run"
        action:@selector(openDocument:) keyEquivalent:@""];
    runItem.target = target;
    NSMenuItem *keyboardSeparator = [NSMenuItem separatorItem];
    [keyboardMenu addItem:keyboardSeparator];
    NSMenuItem *disabledItem = [[NSMenuItem alloc] initWithTitle:@"Unavailable"
        action:NULL keyEquivalent:@""];
    disabledItem.enabled = NO;
    NSMenu *keyboardSubmenu = [[NSMenu alloc] initWithTitle:@"More"];
    NSMenuItem *submenuAction = [keyboardSubmenu addItemWithTitle:@"Run More"
        action:@selector(openDocument:) keyEquivalent:@""];
    submenuAction.target = target;
    NSMenuItem *submenuItem = [keyboardMenu addItemWithTitle:@"More"
        action:NULL keyEquivalent:@""];
    submenuItem.submenu = keyboardSubmenu;
    [keyboardMenu addItem:disabledItem];
    NSWindow *keyBeforeKeyboardMenu = menuApplication.keyWindow;
    if (keyboardSubmenu.supermenu != keyboardMenu ||
        ![keyboardMenu popUpMenuPositioningItem:nil
                                    atLocation:NSMakePoint(20, 30) inView:nil])
        return 37;
    NSWindow *keyboardWindow = menuApplication.keyWindow;
    sendMenuKey(keyboardWindow, 125);
    if (keyboardMenu.highlightedItem != runItem)
        return 38;
    sendMenuKey(keyboardWindow, 126);
    if (keyboardMenu.highlightedItem != submenuItem)
        return 39;
    sendMenuKey(keyboardWindow, 125);
    if (keyboardMenu.highlightedItem != runItem)
        return 40;
    sendMenuKey(keyboardWindow, 125);
    if (keyboardMenu.highlightedItem != submenuItem)
        return 41;
    sendMenuKey(keyboardWindow, 115);
    if (keyboardMenu.highlightedItem != runItem)
        return 51;
    sendMenuKey(keyboardWindow, 119);
    if (keyboardMenu.highlightedItem != submenuItem)
        return 52;
    sendMenuKey(keyboardWindow, 124);
    NSWindow *childMenuWindow = menuApplication.keyWindow;
    if (childMenuWindow == nil || childMenuWindow == keyboardWindow ||
        !childMenuWindow.isVisible)
        return 42;
    sendMenuKey(childMenuWindow, 123);
    if (menuApplication.keyWindow != keyboardWindow ||
        keyboardMenu.highlightedItem != submenuItem)
        return 43;
    sendMenuKey(keyboardWindow, 53);
    if (keyboardMenu.highlightedItem != nil ||
        menuApplication.keyWindow != keyBeforeKeyboardMenu)
        return 44;

    if (![keyboardMenu popUpMenuPositioningItem:runItem
                                    atLocation:NSMakePoint(20, 30) inView:nil])
        return 45;
    keyboardWindow = menuApplication.keyWindow;
    NSInteger actionCountBeforeReturn = actionCount;
    sendMenuKey(keyboardWindow, 36);
    if (actionCount != actionCountBeforeReturn + 1 ||
        keyboardMenu.highlightedItem != nil)
        return 46;
    if (![keyboardMenu popUpMenuPositioningItem:runItem
                                    atLocation:NSMakePoint(20, 30) inView:nil])
        return 47;
    keyboardWindow = menuApplication.keyWindow;
    actionCountBeforeReturn = actionCount;
    sendMenuKey(keyboardWindow, 49);
    if (actionCount != actionCountBeforeReturn + 1 ||
        keyboardMenu.highlightedItem != nil)
        return 48;
    NSApp = previousApplication;
    [keyboardMenu removeItem:submenuItem];
    if (keyboardSubmenu.supermenu != nil)
        return 49;

    NSApp = menuApplication;
    NSMenu *typeAheadMenu = [[NSMenu alloc] initWithTitle:@"Type Ahead"];
    NSMenuItem *appleItem = [typeAheadMenu addItemWithTitle:@"Apple"
        action:NULL keyEquivalent:@""];
    NSMenuItem *apricotItem = [typeAheadMenu addItemWithTitle:@"Apricot"
        action:NULL keyEquivalent:@""];
    NSMenuItem *pineItem = [typeAheadMenu addItemWithTitle:@"Pine"
        action:NULL keyEquivalent:@""];
    NSMenuItem *newYorkItem = [typeAheadMenu addItemWithTitle:@"New York"
        action:NULL keyEquivalent:@""];
    if (![typeAheadMenu popUpMenuPositioningItem:nil
                                     atLocation:NSMakePoint(20, 30) inView:nil])
        return 50;
    NSWindow *typeAheadWindow = menuApplication.keyWindow;
    sendMenuKey(typeAheadWindow, 0);  // a
    sendMenuKey(typeAheadWindow, 35); // p
    sendMenuKey(typeAheadWindow, 15); // r
    if (typeAheadMenu.highlightedItem != apricotItem)
        return 51;
    [typeAheadMenu cancelTracking];

    if (![typeAheadMenu popUpMenuPositioningItem:nil
                                     atLocation:NSMakePoint(20, 30) inView:nil])
        return 55;
    typeAheadWindow = menuApplication.keyWindow;
    sendMenuKey(typeAheadWindow, 45); // n
    sendMenuKey(typeAheadWindow, 14); // e
    sendMenuKey(typeAheadWindow, 13); // w
    sendMenuKey(typeAheadWindow, 49); // space in "New York"
    sendMenuKey(typeAheadWindow, 16); // y
    if (typeAheadMenu.highlightedItem != newYorkItem)
        return 56;
    [typeAheadMenu cancelTracking];

    if (![typeAheadMenu popUpMenuPositioningItem:nil
                                     atLocation:NSMakePoint(20, 30) inView:nil])
        return 52;
    typeAheadWindow = menuApplication.keyWindow;
    sendMenuKey(typeAheadWindow, 0); // a
    if (typeAheadMenu.highlightedItem != appleItem)
        return 53;
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.9]];
    sendMenuKey(typeAheadWindow, 35); // p, after prefix timeout
    if (typeAheadMenu.highlightedItem != pineItem)
        return 54;
    [typeAheadMenu cancelTracking];

    NSMenu *mutatingTypeAheadMenu = [[NSMenu alloc] initWithTitle:@"Live rows"];
    MenuMutatingTitleItem *removedDuringSearch =
        [[MenuMutatingTitleItem alloc] initWithTitle:@"Cherry"
            action:NULL keyEquivalent:@""];
    removedDuringSearch.ownerMenu = mutatingTypeAheadMenu;
    [mutatingTypeAheadMenu addItem:removedDuringSearch];
    NSMenuItem *liveMatch = [mutatingTypeAheadMenu addItemWithTitle:@"Citrus"
        action:NULL keyEquivalent:@""];
    if (![mutatingTypeAheadMenu popUpMenuPositioningItem:nil
        atLocation:NSMakePoint(20, 30) inView:nil])
        return 63;
    NSWindow *mutatingMenuWindow = menuApplication.keyWindow;
    removedDuringSearch.removesOnNextTitleRead = YES;
    sendMenuKey(mutatingMenuWindow, 8); // c; removes the first snapshot row
    if (mutatingTypeAheadMenu.numberOfItems != 1 ||
        [mutatingTypeAheadMenu itemAtIndex:0] != liveMatch ||
        mutatingTypeAheadMenu.highlightedItem != liveMatch)
        return 64;
    [mutatingTypeAheadMenu cancelTracking];

    NSMenu *exitMenu = [[NSMenu alloc] initWithTitle:@"Pointer exit"];
    [exitMenu addItemWithTitle:@"Dismiss" action:NULL keyEquivalent:@""];
    if (![exitMenu popUpMenuPositioningItem:nil
                                atLocation:NSMakePoint(20, 30) inView:nil])
        return 57;
    NSWindow *exitWindow = menuApplication.keyWindow;
    [exitWindow.contentView mouseExited:nil];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.25]];
    if (exitWindow.isVisible || menuApplication.keyWindow != previousApplication.keyWindow)
        return 58;

    NSMenu *exitParent = [[NSMenu alloc] initWithTitle:@"Parent exit"];
    NSMenu *exitChild = [[NSMenu alloc] initWithTitle:@"Child exit"];
    [exitChild addItemWithTitle:@"Child item" action:NULL keyEquivalent:@""];
    NSMenuItem *exitSubmenuItem = [exitParent addItemWithTitle:@"Child"
        action:NULL keyEquivalent:@""];
    exitSubmenuItem.submenu = exitChild;
    if (![exitParent popUpMenuPositioningItem:nil
                                  atLocation:NSMakePoint(20, 30) inView:nil])
        return 59;
    NSWindow *exitParentWindow = menuApplication.keyWindow;
    sendMenuKey(exitParentWindow, 125);
    sendMenuKey(exitParentWindow, 124);
    NSWindow *exitChildWindow = menuApplication.keyWindow;
    if (exitChildWindow == exitParentWindow || !exitChildWindow.isVisible)
        return 60;
    [exitParentWindow.contentView mouseExited:nil];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.25]];
    if (!exitParentWindow.isVisible || !exitChildWindow.isVisible)
        return 61;
    [exitChildWindow.contentView mouseExited:nil];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.45]];
    if (exitParentWindow.isVisible || exitChildWindow.isVisible ||
        menuApplication.keyWindow != previousApplication.keyWindow)
        return 62;

    NSApp = previousApplication;

    [menu removeItem:close];
    if (menu.numberOfItems != 1 || close.menu != nil)
        return 3;
    [menu removeItemAtIndex:0];
    if (menu.numberOfItems != 0 || open.menu != nil)
        return 6;
    [menu removeAllItems];
    return menu.numberOfItems == 0 && open.menu == nil ? 0 : 4;
}
