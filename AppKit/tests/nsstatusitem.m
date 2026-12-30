// SPDX-License-Identifier: MIT
// Exercises the in-process status-item model only (no menu or window server).
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface StatusItemActionTarget : NSObject
@property (nonatomic) NSUInteger activationCount;
- (void)activate:(id)sender;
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
@property (nonatomic, strong) NSMenu *menu;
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
    NSStatusItem *item = [[NSStatusItem alloc] init];
    StatusItemButtonProbe *button = [[StatusItemButtonProbe alloc] init];
    Ivar buttonSlot = class_getInstanceVariable([NSStatusItem class], "_fView");
    if (buttonSlot == NULL)
        return 8;
    object_setIvar(item, buttonSlot, button);
    item.length = 24.0;
    item.visible = NO;
    item.enabled = NO;
    item.title = nil;
    item.action = NULL;
    if (item.length != 24.0 || item.isVisible || item.isEnabled ||
        item.title != nil || item.action != NULL)
        return 1;

    item.length = -4.0;
    item.visible = YES;
    item.enabled = YES;
    if (item.length != 24.0 || !item.isVisible || !item.isEnabled)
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
    return item.target == nil && weakTarget == nil ? 0 : 7;
}
