// SPDX-License-Identifier: MIT
// Desktop regressions for key-equivalent matching and dispatch.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>

@interface NSMenuKeyEquivalentTarget : NSObject
@property (nonatomic) NSInteger count;
- (void)run:(id)sender;
@end
@implementation NSMenuKeyEquivalentTarget
- (void)run:(id)sender { (void)sender; self.count++; }
@end

@interface NSMenuKeyEquivalentEvent : NSObject
@property (nonatomic) NSUInteger type;
@property (nonatomic) NSUInteger keyCode;
@property (nonatomic) unsigned long long modifierFlags;
@property (nonatomic, copy) NSString *charactersIgnoringModifiers;
- (BOOL)enabled;
- (void)setEnabled:(BOOL)enabled;
- (BOOL)isEnabled;
- (void)setIsEnabled:(BOOL)enabled;
@end
@implementation NSMenuKeyEquivalentEvent
- (BOOL)enabled { return YES; }
- (void)setEnabled:(BOOL)enabled { (void)enabled; }
- (BOOL)isEnabled { return YES; }
- (void)setIsEnabled:(BOOL)enabled { (void)enabled; }
@end

int main(void)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Keys"];
    NSMenuKeyEquivalentTarget *target = [[NSMenuKeyEquivalentTarget alloc] init];
    NSMenuItem *disabled = [[NSMenuItem alloc] initWithTitle:@"Disabled"
        action:@selector(run:) keyEquivalent:@"a"];
    NSMenuItem *enabled = [[NSMenuItem alloc] initWithTitle:@"Enabled"
        action:@selector(run:) keyEquivalent:@"a"];
    disabled.target = target;
    enabled.target = target;
    disabled.keyEquivalentModifierMask = NSEventModifierFlagCommand;
    enabled.keyEquivalentModifierMask = NSEventModifierFlagCommand;
    [disabled setEnabled:NO];
    [menu addItem:disabled];
    [menu addItem:enabled];
    NSMenuKeyEquivalentEvent *event = [[NSMenuKeyEquivalentEvent alloc] init];
    event.type = NSEventTypeKeyDown;
    event.keyCode = 0;
    event.modifierFlags = NSEventModifierFlagCommand;
    event.charactersIgnoringModifiers = @"";
    if (![menu performKeyEquivalent:event] || target.count != 1)
        return 1;
    event.modifierFlags = NSEventModifierFlagCommand | NSEventModifierFlagShift;
    if ([menu performKeyEquivalent:event] || target.count != 1)
        return 5;
    event.modifierFlags = NSEventModifierFlagCommand;

    NSMenuItem *alternate = [[NSMenuItem alloc] initWithTitle:@"Alternate"
        action:@selector(run:) keyEquivalent:@"a"];
    alternate.target = target;
    alternate.alternate = YES;
    alternate.keyEquivalentModifierMask = NSEventModifierFlagCommand |
        NSEventModifierFlagOption;
    [menu removeAllItems];
    [menu addItem:alternate];
    if ([menu performKeyEquivalent:event] || target.count != 1)
        return 2;

    event.modifierFlags = NSEventModifierFlagCommand | NSEventModifierFlagOption;
    if (![menu performKeyEquivalent:event] || target.count != 2)
        return 3;

    alternate.hidden = YES;
    alternate.allowsKeyEquivalentWhenHidden = YES;
    if (![menu performKeyEquivalent:event] || target.count != 3)
        return 4;
    return 0;
}
