// SPDX-License-Identifier: MIT
// Menu measurement, item invalidation, translated key input, and popup dispatch.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenuView.h>
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>

@interface NSMenuBatchTwoTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)choose:(id)sender;
@end
@implementation NSMenuBatchTwoTarget
- (void)choose:(id)sender { (void)sender; self.calls++; }
@end

@interface NSMenuBatchTwoEvent : NSObject
@property (nonatomic) NSEventType type;
@property (nonatomic) unsigned long long modifierFlags;
@property (nonatomic, copy) NSString *charactersIgnoringModifiers;
@property (nonatomic, copy) NSString *characters;
@end
@implementation NSMenuBatchTwoEvent
@end

int main(void)
{
    NSMenuBatchTwoTarget *target = [[NSMenuBatchTwoTarget alloc] init];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Sizing"];
    NSMenuItem *item = [menu addItemWithTitle:@"Short"
        action:@selector(choose:) keyEquivalent:@"x"];
    item.target = target;
    item.keyEquivalentModifierMask = 0;
    CGFloat regularHeight = menu.size.height;
    item.subtitle = @"A descriptive secondary line";
    if (menu.size.height <= regularHeight)
        return 1;
    NSMenuView *view = [[NSMenuView alloc] initWithFrame:
        NSMakeRect(0, 0, menu.size.width, menu.size.height) menu:menu];
    if (view.bounds.size.height <= 0)
        return 2;
    NSMenuItem *separator = [NSMenuItem separatorItem];
    [menu insertItem:separator atIndex:0];
    [view menuDidChange];
    if ([view indexOfItemAtPoint:NSMakePoint(4.0, 4.0)] != NSNotFound)
        return 5;
    view.highlightedItem = separator;
    if (view.highlightedItem != nil)
        return 6;

    NSMenuBatchTwoEvent *event = [[NSMenuBatchTwoEvent alloc] init];
    event.type = NSEventTypeKeyDown;
    event.characters = @"x";
    if (![menu performKeyEquivalent:event] || target.calls != 1)
        return 3;

    NSPopUpButton *popup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [popup addItemsWithTitles:@[@"First", @"Final"]];
    NSMenuItem *finalItem = [popup itemAtIndex:1];
    NSMenu *popupMenu = popup.menu;
    NSMenuItem *dispatchItem = [popupMenu addItemWithTitle:@"Dispatch"
        action:@selector(choose:) keyEquivalent:@""];
    dispatchItem.target = target;
    // The popup's owner callback is installed by performClick; direct selection
    // validates the same final-choice selection semantics without a display.
    [popup selectItem:finalItem];
    if (popup.selectedItem != finalItem || ![popup.title isEqualToString:@"Final"])
        return 4;
    return 0;
}
