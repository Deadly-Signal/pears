// SPDX-License-Identifier: MIT
// Static ABI fixture for the Finder accessibility role constants.
#import <AppKit/NSAccessibility.h>

int main(void)
{
    return [NSAccessibilityGroupRole isEqualToString:@"NSAccessibilityGroupRole"] &&
           [NSAccessibilityImageRole isEqualToString:@"NSAccessibilityImageRole"]
        ? 0 : 1;
}
