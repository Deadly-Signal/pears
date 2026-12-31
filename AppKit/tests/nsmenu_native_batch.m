// SPDX-License-Identifier: MIT
// Native menu metrics, cell state, tracking, and popup choice regression checks.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenuView.h>
#import <AppKit/NSPopUpButton.h>
#import <Foundation/NSArray.h>

@interface NSMenuNativeBatchTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)choose:(id)sender;
@end

@implementation NSMenuNativeBatchTarget
- (void)choose:(id)sender
{
    (void)sender;
    self.calls++;
}
@end

int main(void)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Native"];
    NSMenuItem *item = [menu addItemWithTitle:@"Enabled"
        action:@selector(choose:) keyEquivalent:@"k"];
    item.keyEquivalentModifierMask = 0;
    item.state = 1;
    item.subtitle = @"Secondary";
    item.indentationLevel = 2;

    NSSize measured = menu.size;
    if (measured.width < 128.0 || measured.height < 40.0)
        return 1;
    NSMenuView *cellView = [[NSMenuView alloc] initWithFrame:
        NSMakeRect(0.0, 0.0, measured.width, measured.height) menu:menu];
    if ([cellView indexOfItemAtPoint:NSMakePoint(4.0, 2.0)] != NSNotFound)
        return 2;
    if ([cellView indexOfItemAtPoint:NSMakePoint(40.0, measured.height * 0.5)] != 0)
        return 3;

    NSMenuItem *separator = [NSMenuItem separatorItem];
    [menu addItem:separator];
    if (separator.enabled || [menu indexOfItem:separator] != 1)
        return 4;
    item.hidden = YES;
    if ([menu indexOfItemWithTitle:@"Enabled"] != -1)
        return 5;
    item.hidden = NO;

    NSMenu *submenu = [[NSMenu alloc] initWithTitle:@"Child"];
    [submenu addItemWithTitle:@"Child choice" action:NULL keyEquivalent:@""];
    item.submenu = submenu;
    if (!item.hasSubmenu || submenu.supermenu != menu)
        return 6;
    item.submenu = nil;

    NSMenuNativeBatchTarget *target = [[NSMenuNativeBatchTarget alloc] init];
    item.target = target;
    [menu performActionForItemAtIndex:0];
    if (target.calls != 1)
        return 7;

    NSPopUpButton *popup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [popup addItemsWithTitles:@[@"First", @"Final"]];
    NSMenuItem *first = [popup itemAtIndex:0];
    NSMenuItem *final = [popup itemAtIndex:1];
    [popup selectItem:final];
    if (popup.selectedItem != final || ![popup.title isEqualToString:@"Final"] ||
        first.state != 0 || final.state != 1)
        return 8;
    popup.altersStateOfSelectedItem = NO;
    if (final.state != 0)
        return 9;
    return 0;
}
