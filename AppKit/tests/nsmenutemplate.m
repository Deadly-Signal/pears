// SPDX-License-Identifier: MIT
// Checks the menu-template wrapper's title, owner, and menu accessors.
#import <AppKit/NSMenuTemplate.h>
#import <AppKit/NSMenu.h>

int main(void)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Template"];
    NSMenuTemplate *template = [[NSMenuTemplate alloc] initWithMenu:menu];
    id owner = [NSObject new];
    template.owner = owner;
    if (template.menu != menu || template.numberOfItems != 0 ||
        template.owner != owner || ![template.title isEqualToString:@"Template"])
        return 1;
    template.title = @"Updated";
    if (![menu.title isEqualToString:@"Updated"])
        return 2;
    return 0;
}
