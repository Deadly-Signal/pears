// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSAccessibilityElement.h>
#import <CoreGraphics/CGGeometry.h>

@class NSTouchBarInputMethodCandidate;
@protocol NSInputMethodUICandidateAccessibilityTarget;

@interface NSInputMethodUICandidateAccessibilityElement : NSAccessibilityElement {
@private
    NSTouchBarInputMethodCandidate *_candidate;
    id _target;
    CGRect _frame;
}
- (instancetype)initWithCandidate:(NSTouchBarInputMethodCandidate *)candidate frame:(CGRect)frame;
@property (retain, nonatomic) NSTouchBarInputMethodCandidate *candidate;
@property (nonatomic) CGRect frame;
@property (weak, nonatomic) id target;
- (id)accessibilityDescription;
- (CGRect)accessibilityFrame;
- (CGRect)accessibilityFrameInParentSpace;
- (id)accessibilityHitTest:(CGPoint)point;
- (id)accessibilityLabel;
- (id)accessibilityParent;
- (BOOL)accessibilityPerformPress;
- (id)accessibilityRoleDescription;
- (id)accessibilityTitle;
- (id)accessibilityValueDescription;
@end
