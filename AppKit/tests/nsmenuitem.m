// SPDX-License-Identifier: MIT
// Focused checks for NSMenuItem submenu graph cycle rejection.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>

int main(void)
{
    NSMenu *root = [[NSMenu alloc] initWithTitle:@"Root"];
    NSMenu *child = [[NSMenu alloc] initWithTitle:@"Child"];
    NSMenu *grandchild = [[NSMenu alloc] initWithTitle:@"Grandchild"];
    NSMenuItem *childLink = [root addItemWithTitle:@"Child"
        action:NULL keyEquivalent:@""];
    NSMenuItem *grandchildLink = [child addItemWithTitle:@"Grandchild"
        action:NULL keyEquivalent:@""];
    [grandchildLink setSubmenu:grandchild];
    [childLink setSubmenu:child];
    if (child.supermenu != root || grandchild.supermenu != child)
        return 1;

    // Linking the root beneath a descendant would create an ancestor loop.
    [grandchildLink setSubmenu:root];
    if (grandchildLink.submenu != grandchild || root.supermenu != nil)
        return 2;

    childLink.state = -1;
    NSMenuItem *copy = [childLink copy];
    if (childLink.state != -1 || copy.state != -1 || copy == childLink ||
        copy.menu != nil || copy.submenu != child)
        return 3;

    [childLink setSubmenu:nil];
    if (child.supermenu != nil)
        return 4;

    NSMenuItem *separator = [NSMenuItem separatorItem];
    NSMenuItem *separatorCopy = [separator copy];
    if (!separatorCopy.separatorItem || separatorCopy.enabled ||
        separatorCopy.menu != nil)
        return 5;
    return 0;
}
