// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSString.h>

// Role identifiers are NSString values consumed by the accessibility APIs.
typedef NSString *NSAccessibilityRole;

FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityGroupRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityImageRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityButtonRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityToolbarRole;
