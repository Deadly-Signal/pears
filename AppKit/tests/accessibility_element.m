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
        element.accessibilityFrame.size.height != frame.size.height ||
        !element.isAccessibilityElement)
        return 2;
    if (element.isAccessibilityFocused)
        return 8;
    element.accessibilityFocused = YES;
    if (!element.isAccessibilityFocused)
        return 9;
    element.accessibilityFocused = NO;
    if (element.isAccessibilityFocused)
        return 10;
    NSPoint defaultActivationPoint = element.accessibilityActivationPoint;
    if (defaultActivationPoint.x != 27.5 || defaultActivationPoint.y != 32.5)
        return 3;
    NSRect parentSpaceFrame = NSMakeRect(4, 6, 20, 22);
    element.accessibilityFrameInParentSpace = parentSpaceFrame;
    element.accessibilityActivationPoint = NSMakePoint(18, 19);
    element.accessibilityElement = NO;
    if (element.accessibilityFrameInParentSpace.origin.x != 4 ||
        element.accessibilityFrameInParentSpace.origin.y != 6 ||
        element.accessibilityFrameInParentSpace.size.width != 20 ||
        element.accessibilityFrameInParentSpace.size.height != 22 ||
        element.accessibilityActivationPoint.x != 18 ||
        element.accessibilityActivationPoint.y != 19 ||
        element.isAccessibilityElement)
        return 4;
    element.accessibilityElement = YES;
    if (!element.isAccessibilityElement)
        return 5;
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
        return 6;
    NSAccessibilityElement *child = [[NSAccessibilityElement alloc] init];
    [element accessibilityAddChildElement:child];
    [element accessibilityAddChildElement:child];
    [element accessibilityAddChildElement:(id)@"not an element"];
    if (element.accessibilityChildren.count != 2 ||
        element.accessibilityChildren.lastObject != child ||
        child.accessibilityParent != element)
        return 11;
    element.accessibilityChildren = @[parent];
    if (child.accessibilityParent != nil ||
        parent.accessibilityParent != element)
        return 12;
    if (element.accessibilityPerformCancel ||
        element.accessibilityPerformConfirm ||
        element.accessibilityPerformDecrement ||
        element.accessibilityPerformDelete ||
        element.accessibilityPerformIncrement ||
        element.accessibilityPerformPick ||
        element.accessibilityPerformPress ||
        element.accessibilityPerformRaise ||
        element.accessibilityPerformShowAlternateUI ||
        element.accessibilityPerformShowDefaultUI ||
        element.accessibilityPerformShowMenu)
        return 7;
    return 0;
}
