// SPDX-License-Identifier: MIT
// Exercises the in-process status-item model only (no menu or window server).
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSScreen.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSCell.h>
#import <Foundation/NSArray.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

@interface StatusItemActionTarget : NSObject
@property (nonatomic) NSUInteger activationCount;
- (void)activate:(id)sender;
@end

@interface NSStatusItem (PearsStatusItemSurfaceFixture)
- (void)pearsBindStatusBar:(NSStatusBar *)statusBar window:(NSWindow *)window
                    button:(NSStatusBarButton *)button;
@end

@interface NSStatusBarButton (PearsStatusItemToolTipFixture)
@property (nonatomic, copy) NSString *toolTip;
@property (nonatomic, strong) NSMenu *menu;
@end

@interface NSStatusBar (PearsStatusBarItemCollectionFixture)
- (NSArray *)_statusItems;
@end

@implementation StatusItemActionTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.activationCount++;
}
@end

@interface StatusItemButtonProbe : NSObject
@property (nonatomic, weak) id target;
@property (nonatomic) SEL action;
@property (nonatomic) SEL doubleAction;
@property (nonatomic, strong) id image;
@property (nonatomic, strong) id alternateImage;
@property (nonatomic, strong) NSMenu *menu;
@property (nonatomic, copy) NSString *toolTip;
- (void)dispatchAction;
@end

@implementation StatusItemButtonProbe
- (void)dispatchAction
{
    id target = self.target;
    SEL action = self.action;
    if (target != nil && action != NULL && [target respondsToSelector:action])
        ((void (*)(id, SEL, id))objc_msgSend)(target, action, self);
}
@end

int main(void)
{
    NSStatusBar *statusBar = [NSStatusBar systemStatusBar];
    if (statusBar == nil || statusBar.isVertical || statusBar.thickness <= 0.0)
        return 12;

    NSStatusItem *item = [[NSStatusItem alloc] init];
    NSView *customView = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 37.0, 19.0)];
    if (item.view != nil)
        return 35;
    item.view = customView;
    if (item.view != customView || item.button != (id)customView)
        return 36;
    item.view = nil;
    if (item.view != nil)
        return 37;

    StatusItemButtonProbe *button = [[StatusItemButtonProbe alloc] init];
    Ivar buttonSlot = class_getInstanceVariable([NSStatusItem class], "_fView");
    if (buttonSlot == NULL)
        return 8;
    object_setIvar(item, buttonSlot, button);
    item.length = 24.0;
    item.visible = NO;
    item.enabled = NO;
    item.title = nil;
    item.toolTip = @"Current status";
    item.action = NULL;
    item.doubleAction = @selector(activate:);
    item.highlightMode = YES;
    if (item.length != 24.0 || item.isVisible || item.isEnabled ||
        item.title != nil || ![item.toolTip isEqualToString:@"Current status"] ||
        item.action != NULL ||
        item.doubleAction != @selector(activate:) || !item.highlightMode)
        return 1;

    item.length = -4.0;
    item.visible = YES;
    item.enabled = YES;
    NSMutableString *mutableToolTip = [NSMutableString stringWithString:@"Copied tip"];
    item.toolTip = mutableToolTip;
    [mutableToolTip appendString:@" changed"];
    if (![item.toolTip isEqualToString:@"Copied tip"] ||
        ![button.toolTip isEqualToString:@"Copied tip"])
        return 30;
    if (item.length != -4.0 || !item.isVisible || !item.isEnabled)
        return 2;

    StatusItemActionTarget *target = [[StatusItemActionTarget alloc] init];
    item.target = target;
    item.action = @selector(activate:);
    if (button.target != item.target || button.action != item.action)
        return 9;
    [button dispatchAction];
    if (target.activationCount != 1)
        return 10;
    [item performClick:nil];
    if (target.activationCount != 2)
        return 3;

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Status item"];
    NSMenuItem *entry = [[NSMenuItem alloc] initWithTitle:@"Open"
                                                   action:@selector(activate:)
                                            keyEquivalent:@""];
    [menu addItem:entry];
    entry.target = target;
    [item setMenu:menu];
    if (button.menu != menu)
        return 11;
    [item performClick:nil];
    if (target.activationCount != 2 || menu.highlightedItem != entry)
        return 4;

    [item setMenu:nil];
    [item popUpStatusItemMenu:menu];
    if (menu.highlightedItem != entry)
        return 5;

    item.enabled = NO;
    [item performClick:nil];
    if (target.activationCount != 2)
        return 6;

    item.action = NULL;
    item.target = target;
    __weak StatusItemActionTarget *weakTarget = target;
    target = nil;
    if (item.target != nil || weakTarget != nil)
        return 7;

    NSStatusItem *nativeItem = [[NSStatusItem alloc] init];
    NSMenu *nativeMenu = [[NSMenu alloc] initWithTitle:@"Bound status item"];
    [nativeItem setMenu:nativeMenu];
    NSStatusBarButton *nativeButton = [[NSStatusBarButton alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 24.0, 24.0) inStatusBar:statusBar];
    [nativeItem pearsBindStatusBar:statusBar window:nil button:nativeButton];
    if (nativeItem.button != nativeButton || nativeButton.menu != nativeMenu)
        return 32;
    nativeItem.toolTip = @"Bound item";
    if (![nativeButton.toolTip isEqualToString:@"Bound item"])
        return 31;
    StatusItemActionTarget *nativeTarget = [[StatusItemActionTarget alloc] init];
    nativeItem.target = nativeTarget;
    nativeItem.action = @selector(activate:);
    nativeItem.doubleAction = @selector(activate:);
    if (nativeButton.doubleAction != @selector(activate:))
        return 27;
    [nativeButton performClick:nil];
    if (nativeTarget.activationCount != 1 || nativeItem.button != nativeButton)
        return 13;

    NSStatusItem *layoutItem = [statusBar statusItemWithLength:64.0];
    if ([statusBar _statusItems].count == 0 ||
        [statusBar _statusItems].lastObject != layoutItem)
        return 25;
    NSArray *itemsBeforeForeignRemoval = [statusBar _statusItems];
    NSStatusItem *foreignItem = [[NSStatusItem alloc] init];
    NSStatusItem *foreignBarItem = [statusBar statusItemWithLength:28.0];
    NSArray *itemsBeforeSnapshotMutation = [statusBar _statusItems];
    [statusBar removeStatusItem:foreignItem];
    if ([statusBar _statusItems].count != itemsBeforeSnapshotMutation.count ||
        foreignItem.statusBar != nil)
        return 28;
    [statusBar removeStatusItem:foreignBarItem];
    if (itemsBeforeSnapshotMutation.count != itemsBeforeForeignRemoval.count + 1 ||
        itemsBeforeSnapshotMutation.lastObject != foreignBarItem ||
        [statusBar _statusItems].count != itemsBeforeForeignRemoval.count + 1)
        return 29;
    Ivar windowSlot = class_getInstanceVariable([NSStatusItem class], "_fWindow");
    NSWindow *statusWindow = windowSlot == NULL ? nil : object_getIvar(layoutItem, windowSlot);
    NSScreen *screen = [NSScreen mainScreen];
    if (layoutItem == nil || statusWindow == nil || screen == nil)
        return 14;
    NSRect screenFrame = screen.frame;
    NSRect expectedBarFrame = NSMakeRect(NSMinX(screenFrame),
        NSMaxY(screenFrame) - statusBar.thickness, NSWidth(screenFrame),
        statusBar.thickness);
    if (!NSEqualRects(statusWindow.frame, expectedBarFrame) ||
        fabs(NSWidth(layoutItem.button.frame) - 64.0) > 0.01)
        return 15;

    layoutItem.visible = NO;
    if (!layoutItem.button.hidden)
        return 33;
    layoutItem.visible = YES;
    if (layoutItem.button.hidden ||
        fabs(NSWidth(layoutItem.button.frame) - 64.0) > 0.01)
        return 34;

    layoutItem.length = 32.0;
    if (fabs(NSWidth(layoutItem.button.frame) - 32.0) > 0.01)
        return 16;

    layoutItem.length = -2.0;
    if (fabs(NSWidth(layoutItem.button.frame) - statusBar.thickness) > 0.01)
        return 17;

    layoutItem.length = -1.0;
    layoutItem.title = @"Status";
    double titleSizedWidth = fmin(512.0,
        fmax(statusBar.thickness,
             ((NSCell *)layoutItem.button.cell).cellSize.width));
    if (fabs(NSWidth(layoutItem.button.frame) - titleSizedWidth) > 0.01)
        return 18;

    layoutItem.title = @"A longer status title";
    double expandedTitleWidth = fmin(512.0,
        fmax(statusBar.thickness,
             ((NSCell *)layoutItem.button.cell).cellSize.width));
    if (expandedTitleWidth <= titleSizedWidth ||
        fabs(NSWidth(layoutItem.button.frame) - expandedTitleWidth) > 0.01)
        return 19;

    layoutItem.length = INFINITY;
    if (layoutItem.length != -1.0)
        return 20;
    layoutItem.length = NAN;
    if (layoutItem.length != -1.0)
        return 21;
    NSStatusBarButton *removedButton = layoutItem.button;
    __weak NSStatusItem *weakLayoutItem = layoutItem;
    [statusBar removeStatusItem:layoutItem];
    if ([[statusBar _statusItems] containsObject:layoutItem])
        return 26;
    if (layoutItem.statusBar != nil || layoutItem.button != nil ||
        removedButton.superview != nil)
        return 22;
    [statusBar removeStatusItem:layoutItem];
    if (weakLayoutItem == nil)
        return 23;
    layoutItem = nil;
    if (weakLayoutItem != nil)
        return 24;
    return 0;
}
