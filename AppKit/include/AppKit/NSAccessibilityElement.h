// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSAccessibility.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>

// Stored attribute slice used by Finder's non-view desktop accessibility items.
@interface NSAccessibilityElement : NSObject
+ (instancetype)accessibilityElementWithRole:(NSAccessibilityRole)role
                                       frame:(NSRect)frame
                                       label:(NSString *)label
                                      parent:(id)parent;

@property (nonatomic, copy) NSAccessibilityRole accessibilityRole;
@property (nonatomic) NSRect accessibilityFrame;
@property (nonatomic) NSRect accessibilityFrameInParentSpace;
@property (nonatomic, getter=isAccessibilityElement) signed char accessibilityElement;
@property (nonatomic, getter=isAccessibilityFocused) signed char accessibilityFocused;
@property (nonatomic) NSPoint accessibilityActivationPoint;
@property (nonatomic, copy) NSString *accessibilityLabel;
@property (nonatomic, copy) NSString *accessibilityTitle;
@property (nonatomic, weak) id accessibilityParent;
@property (nonatomic, copy) NSArray *accessibilityChildren;
@property (nonatomic, copy) NSArray *accessibilityChildrenInNavigationOrder;
@property (nonatomic, copy) NSString *accessibilityHelp;
@property (nonatomic, copy) NSString *accessibilityRoleDescription;
@property (nonatomic, strong) id accessibilityValue;

- (void)accessibilityAddChildElement:(id)element;
- (signed char)accessibilityPerformCancel;
- (signed char)accessibilityPerformConfirm;
- (signed char)accessibilityPerformDecrement;
- (signed char)accessibilityPerformDelete;
- (signed char)accessibilityPerformIncrement;
- (signed char)accessibilityPerformPick;
- (signed char)accessibilityPerformPress;
- (signed char)accessibilityPerformRaise;
- (signed char)accessibilityPerformShowAlternateUI;
- (signed char)accessibilityPerformShowDefaultUI;
- (signed char)accessibilityPerformShowMenu;
@end
