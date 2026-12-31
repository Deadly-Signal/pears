// SPDX-License-Identifier: MIT
// Focused menu input, measurement, validation, and popup-state regressions.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSEvent.h>

@interface NSMenuInputBatchTarget : NSObject
@property (nonatomic) NSInteger actions;
- (void)activate:(id)sender;
- (BOOL)validateMenuItem:(NSMenuItem *)item;
@end

@implementation NSMenuInputBatchTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.actions++;
}
- (BOOL)validateMenuItem:(NSMenuItem *)item
{
    return ![item.title isEqualToString:@"Unavailable"];
}
@end

@interface NSMenuInputBatchEvent : NSObject
@property (nonatomic) NSUInteger type;
@property (nonatomic) NSUInteger keyCode;
@property (nonatomic) unsigned long long modifierFlags;
@property (nonatomic, copy) NSString *charactersIgnoringModifiers;
@end

@implementation NSMenuInputBatchEvent
@end

@interface NSMenuInputBatchDelegate : NSObject <NSMenuDelegate>
@property (nonatomic) NSInteger highlights;
@property (nonatomic, weak) NSMenuItem *lastHighlightedItem;
- (void)menu:(NSMenu *)menu willHighlightItem:(NSMenuItem *)item;
@end

@implementation NSMenuInputBatchDelegate
- (void)menu:(NSMenu *)menu willHighlightItem:(NSMenuItem *)item
{
    (void)menu;
    self.highlights++;
    self.lastHighlightedItem = item;
}
@end

int main(void)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Input"];
    NSMenuInputBatchDelegate *delegate = [[NSMenuInputBatchDelegate alloc] init];
    menu.delegate = delegate;
    NSMenuInputBatchTarget *target = [[NSMenuInputBatchTarget alloc] init];
    NSMenuItem *available = [menu addItemWithTitle:@"Available"
        action:@selector(activate:) keyEquivalent:@"a"];
    available.target = target;
    available.keyEquivalentModifierMask = NSEventModifierFlagCommand;
    NSMenuItem *unavailable = [menu addItemWithTitle:@"Unavailable"
        action:@selector(activate:) keyEquivalent:@"b"];
    unavailable.target = target;
    [menu update];
    if (unavailable.enabled || !available.enabled)
        return 1;
    [menu highlightItem:available];
    [menu highlightItem:nil];
    if (delegate.highlights != 2 || delegate.lastHighlightedItem != nil)
        return 9;

    NSMenuInputBatchEvent *event = [[NSMenuInputBatchEvent alloc] init];
    event.type = NSEventTypeKeyDown;
    event.modifierFlags = NSEventModifierFlagCommand | NSEventModifierFlagShift;
    event.charactersIgnoringModifiers = @"A";
    if ([menu performKeyEquivalent:event] || target.actions != 0)
        return 2;
    event.modifierFlags = NSEventModifierFlagCommand;
    if (![menu performKeyEquivalent:event] || target.actions != 1)
        return 6;

    available.hidden = YES;
    if ([menu performKeyEquivalent:event] || target.actions != 1)
        return 7;
    available.allowsKeyEquivalentWhenHidden = 1;
    if (![menu performKeyEquivalent:event] || target.actions != 2)
        return 8;
    available.hidden = NO;
    available.allowsKeyEquivalentWhenHidden = 0;

    NSSize originalSize = menu.size;
    available.subtitle = @"A deliberately wide secondary description";
    available.keyEquivalent = @"command-option-shift-a";
    if (menu.size.width <= originalSize.width)
        return 3;

    NSPopUpButton *popup = [[NSPopUpButton alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 120.0, 24.0)];
    [popup addItemWithTitle:@"First"];
    [popup addItemWithTitle:@"Second"];
    [popup selectItemAtIndex:1];
    if (popup.selectedItem != [popup itemAtIndex:1] ||
        [popup itemAtIndex:1].state != 1 ||
        [popup itemAtIndex:0].state != 0)
        return 4;
    [popup removeItemAtIndex:1];
    if (popup.selectedItem != [popup itemAtIndex:0] ||
        [popup itemAtIndex:0].state != 1)
        return 5;
    return 0;
}
