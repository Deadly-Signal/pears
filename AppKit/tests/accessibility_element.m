// SPDX-License-Identifier: MIT
// Cross-link and exercise Finder's selected accessibility element ABI.
#import <AppKit/NSAccessibilityElement.h>

int main(void)
{
    NSRect frame = NSMakeRect(13, 17, 29, 31);
    NSAccessibilityElement *parent = [[NSAccessibilityElement alloc] init];
    NSAccessibilityElement *element =
        [NSAccessibilityElement accessibilityElementWithRole:NSAccessibilityImageRole
                                                       frame:frame
                                                       label:@"Desktop item"
                                                      parent:parent];
    if (element == nil || element.accessibilityParent != parent ||
        ![element.accessibilityRole isEqualToString:NSAccessibilityImageRole] ||
        ![element.accessibilityLabel isEqualToString:@"Desktop item"])
        return 1;
    if (element.accessibilityFrame.origin.x != frame.origin.x ||
        element.accessibilityFrame.origin.y != frame.origin.y ||
        element.accessibilityFrame.size.width != frame.size.width ||
        element.accessibilityFrame.size.height != frame.size.height)
        return 2;
    element.accessibilityTitle = @"Selected item";
    element.accessibilityChildren = @[parent];
    element.accessibilityChildrenInNavigationOrder = @[parent];
    element.accessibilityHelp = @"Opens the selected desktop item";
    element.accessibilityRoleDescription = @"Image";
    element.accessibilityValue = @"Selected item";
    if (![element.accessibilityTitle isEqualToString:@"Selected item"] ||
        element.accessibilityChildren.count != 1 ||
        element.accessibilityChildrenInNavigationOrder.count != 1 ||
        ![element.accessibilityHelp isEqualToString:@"Opens the selected desktop item"] ||
        ![element.accessibilityRoleDescription isEqualToString:@"Image"] ||
        ![element.accessibilityValue isEqual:@"Selected item"])
        return 3;
    return 0;
}
