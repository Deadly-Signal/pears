// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>

NS_ASSUME_NONNULL_BEGIN

// Role identifiers are NSString values consumed by the accessibility APIs.
typedef NSString *NSAccessibilityRole;

FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityGroupRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityImageRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityButtonRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityToolbarRole;

FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityApplicationRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityWindowRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilitySheetRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityDialogRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityTextFieldRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityTextAreaRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityStaticTextRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityCheckBoxRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityRadioButtonRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityPopUpButtonRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityMenuButtonRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityMenuRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityMenuItemRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityTableRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityRowRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityColumnRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityCellRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityListRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityOutlineRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilitySliderRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityValueIndicatorRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityProgressIndicatorRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityScrollAreaRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityScrollBarRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityTabGroupRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityTabRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityLinkRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityDisclosureTriangleRole;
FOUNDATION_EXPORT NSAccessibilityRole const NSAccessibilityStepperRole;
FOUNDATION_EXPORT NSString * const NSAccessibilitySystemDialogSubrole;

// Returns the standard human-readable description for a role and optional
// subrole. Unknown identifiers are returned unchanged for forward
// compatibility with custom accessibility roles.
FOUNDATION_EXPORT NSString *NSAccessibilityRoleDescription(
    NSAccessibilityRole _Nullable role, NSString * _Nullable subrole);

FOUNDATION_EXPORT NSString * const NSAccessibilityFocusedUIElementChangedNotification;
FOUNDATION_EXPORT NSString * const NSAccessibilitySelectedChildrenChangedNotification;
FOUNDATION_EXPORT NSString * const NSAccessibilityChildrenChangedNotification;
FOUNDATION_EXPORT void NSAccessibilityPostNotification(id element,
                                                       NSString *notification);

// Optional process-local hooks; returning NO from an action handler permits
// the runtime service or the element's local action implementation to run.
typedef signed char (^NSAccessibilityActionHandler)(id element,
                                                     NSString *action);
typedef void (^NSAccessibilityNotificationHandler)(id element,
                                                    NSString *notification);
FOUNDATION_EXPORT void NSAccessibilitySetActionHandler(
    NSAccessibilityActionHandler _Nullable handler);
FOUNDATION_EXPORT void NSAccessibilitySetNotificationHandler(
    NSAccessibilityNotificationHandler _Nullable handler);

@class NSAccessibilityCustomRotor;
@protocol NSAccessibilityElementLoading <NSObject>
- (id _Nullable)accessibilityElementWithToken:(id)token;
@end
@protocol NSAccessibilityCustomRotorItemSearchDelegate <NSObject>
- (id _Nullable)rotor:(NSAccessibilityCustomRotor *)rotor
    itemForSearchParameters:(id)parameters;
@end

@interface NSObject (NSAccessibilityCustomRotors)
- (NSArray<NSAccessibilityCustomRotor *> *)accessibilityCustomRotors;
- (void)setAccessibilityCustomRotors:(NSArray<NSAccessibilityCustomRotor *> *)rotors;
@end

NS_ASSUME_NONNULL_END
