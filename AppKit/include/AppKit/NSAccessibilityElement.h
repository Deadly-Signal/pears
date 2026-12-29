// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSAccessibility.h>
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
@property (nonatomic, copy) NSString *accessibilityLabel;
@property (nonatomic, copy) NSString *accessibilityTitle;
@property (nonatomic, weak) id accessibilityParent;
@end
