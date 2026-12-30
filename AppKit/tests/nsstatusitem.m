// SPDX-License-Identifier: MIT
// Exercises the in-process status-item model only (no menu or window server).
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>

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

int main(void)
{
    NSStatusItem *item = [[NSStatusItem alloc] init];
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
    [item performClick:nil];
    if (target.activationCount != 1)
        return 3;

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Status item"];
    NSMenuItem *entry = [[NSMenuItem alloc] initWithTitle:@"Open"
                                                   action:@selector(activate:)
                                            keyEquivalent:@""];
    [menu addItem:entry];
    entry.target = target;
    [item setMenu:menu];
    [item performClick:nil];
    if (target.activationCount != 1 || menu.highlightedItem != entry)
        return 4;

    [item setMenu:nil];
    [item popUpStatusItemMenu:menu];
    if (menu.highlightedItem != entry)
        return 5;

    item.enabled = NO;
    [item performClick:nil];
    if (target.activationCount != 1)
        return 6;

    item.action = NULL;
    item.target = target;
    __weak StatusItemActionTarget *weakTarget = target;
    target = nil;
    return item.target == nil && weakTarget == nil ? 0 : 7;
}
