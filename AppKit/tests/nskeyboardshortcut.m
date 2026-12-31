// SPDX-License-Identifier: MIT
#import <AppKit/NSKeyboardShortcut.h>
#import <AppKit/NSEvent.h>

int main(void)
{
    NSKeyboardShortcut *shortcut = [[NSKeyboardShortcut alloc]
        initWithKeyEquivalent:@"s" modifierMask:NSEventModifierFlagCommand];
    NSKeyboardShortcut *copy = [shortcut copy];
    return [shortcut.localizedDisplayName isEqual:@"⌘S"] &&
        [shortcut isEqual:copy] ? 0 : 1;
}
