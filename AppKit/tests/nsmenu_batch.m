// SPDX-License-Identifier: MIT
// Consolidated menu dispatch, validation, and popup selection regression.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSMenuView.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>

@interface NSMenuBatchTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)choose:(id)sender;
- (BOOL)validateMenuItem:(NSMenuItem *)item;
@end
@implementation NSMenuBatchTarget
- (void)choose:(id)sender { (void)sender; self.calls++; }
- (BOOL)validateMenuItem:(NSMenuItem *)item { return item.tag != 99; }
@end

@interface NSMenuBatchEvent : NSObject
@property (nonatomic) NSEventType type;
@property (nonatomic) unsigned short keyCode;
@property (nonatomic) unsigned long long modifierFlags;
@property (nonatomic, copy) NSString *charactersIgnoringModifiers;
@end
@implementation NSMenuBatchEvent
@end

int main(void)
{
    NSMenuBatchTarget *target = [[NSMenuBatchTarget alloc] init];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Batch"];
    NSMenuItem *first = [menu addItemWithTitle:@"First"
        action:@selector(choose:) keyEquivalent:@""];
    first.target = target;
    NSMenuItem *blocked = [menu addItemWithTitle:@"Unavailable"
        action:@selector(choose:) keyEquivalent:@""];
    blocked.target = target;
    blocked.tag = 99;
    [menu update];
    if (!first.enabled || blocked.enabled)
        return 1;
    NSMenuItem *separator = [NSMenuItem separatorItem];
    [menu insertItem:separator atIndex:1];
    NSMenuItem *second = [menu addItemWithTitle:@"Second"
        action:@selector(choose:) keyEquivalent:@"s"];
    second.target = target;
    second.keyEquivalentModifierMask = 0;
    if (menu.size.width < 144.0 || menu.size.height < 60.0)
        return 2;
    NSMenuView *view = [[NSMenuView alloc] initWithFrame:
        NSMakeRect(0.0, 0.0, menu.size.width, menu.size.height) menu:menu];
    if ([view indexOfItemAtPoint:NSMakePoint(8.0, 32.0)] != NSNotFound)
        return 3;

    NSMenuBatchEvent *event = [[NSMenuBatchEvent alloc] init];
    event.type = NSEventTypeKeyDown;
    event.charactersIgnoringModifiers = @"s";
    if (![menu performKeyEquivalent:event] || target.calls != 1)
        return 4;
    event.modifierFlags = NSEventModifierFlagCommand;
    if ([menu performKeyEquivalent:event] || target.calls != 1)
        return 5;

    NSPopUpButton *popup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [popup addItemsWithTitles:@[@"One", @"Two"]];
    NSMenuItem *one = [popup itemAtIndex:0];
    NSMenuItem *two = [popup itemAtIndex:1];
    [popup selectItem:two];
    if (popup.selectedItem != two || one.state != 0 || two.state != 1)
        return 6;
    [popup selectItem:one];
    if (popup.selectedItem != one || two.state != 0 ||
        ![popup.title isEqualToString:@"One"])
        return 7;
    popup.pullsDown = 1;
    popup.pullsDown = 0;
    [popup removeItemAtIndex:0];
    if (popup.selectedItem != [popup itemAtIndex:0] ||
        ![popup.title isEqualToString:@"Two"])
        return 8;
    return 0;
}
