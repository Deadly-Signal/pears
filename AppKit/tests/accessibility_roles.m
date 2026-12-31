// SPDX-License-Identifier: MIT
// Static ABI fixture for the Finder accessibility role constants.
#import <AppKit/NSAccessibility.h>

int main(void)
{
    BOOL constantsMatch =
        [NSAccessibilityGroupRole isEqualToString:@"AXGroup"] &&
        [NSAccessibilityImageRole isEqualToString:@"AXImage"] &&
        [NSAccessibilityButtonRole isEqualToString:@"AXButton"] &&
        [NSAccessibilityTextFieldRole isEqualToString:@"AXTextField"] &&
        [NSAccessibilityTableRole isEqualToString:@"AXTable"];
    BOOL descriptionsMatch =
        [NSAccessibilityRoleDescription(NSAccessibilityButtonRole, nil)
            isEqualToString:@"button"] &&
        [NSAccessibilityRoleDescription(NSAccessibilityTextFieldRole, nil)
            isEqualToString:@"text field"] &&
        [NSAccessibilityRoleDescription(NSAccessibilityWindowRole,
            @"AXCloseButton")
            isEqualToString:@"close button"] &&
        [NSAccessibilityRoleDescription(@"NSAccessibilityVendorWidgetRole", nil)
            isEqualToString:@"NSAccessibilityVendorWidgetRole"] &&
        [NSAccessibilityRoleDescription(nil, nil) isEqualToString:@""];
    return constantsMatch && descriptionsMatch ? 0 : 1;
}
