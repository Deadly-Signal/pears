// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSGeometry.h>

@class NSGradient;
@class NSLayoutPoint;

@interface NSLinearGradientView : NSView {
@private
    NSGradient *gradient;
    NSLayoutPoint *gradientStartPoint;
    NSLayoutPoint *gradientEndPoint;
    id _displayLink;
    signed char _speedApplicationTime;
    double speed;
    double offset;
    unsigned long long startEdgeMode;
    unsigned long long endEdgeMode;
    id _normalizedGradientStartPointXConstraint;
    id _normalizedGradientStartPointYConstraint;
    id _normalizedGradientEndPointXConstraint;
    id _normalizedGradientEndPointYConstraint;
    id _observations;
    NSPoint _effectiveGradientStartPoint;
    NSPoint _effectiveGradientEndPoint;
    float normalizedPointHoldingPriority;
}
@property (nonatomic, retain) NSGradient *gradient;
@property (nonatomic, retain) NSLayoutPoint *gradientStartPoint;
@property (nonatomic, retain) NSLayoutPoint *gradientEndPoint;
@property (nonatomic) double speed;
@property (nonatomic) double offset;
@property (nonatomic) unsigned long long startEdgeMode;
@property (nonatomic) unsigned long long endEdgeMode;
@property (nonatomic) NSPoint normalizedGradientStartPoint;
@property (nonatomic) NSPoint normalizedGradientEndPoint;
@property (nonatomic) float normalizedPointHoldingPriority;
- (void)drawRect:(NSRect)rect;
@end
