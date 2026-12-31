// SPDX-License-Identifier: MIT
#import <AppKit/NSComboButton.h>
#import <AppKit/NSMenu.h>

int main(void)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Actions"];
    NSComboButton *button = [NSComboButton comboButtonWithTitle:@"Actions"
        menu:menu target:nil action:NULL];
    return button.menu == menu && [button.title isEqual:@"Actions"] ? 0 : 1;
}
