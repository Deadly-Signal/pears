// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
#import <CoreGraphics/CGGeometry.h>
@interface _NSScrollingRubberbandFilter : NSObject
@property CGPoint constrainedClippingOrigin;
@property CGSize clippingSize;
@property CGRect documentFrame;
@property(getter=isFlipped) signed char flipped;
@property signed char allowsHorizontalRubberbanding;
@property signed char allowsVerticalRubberbanding;
@property double pointsPerPixel;
@property CGAffineTransform affineTransformOfContent;
@property double stiffness;
@property CGPoint scrollPosition;
@property(readonly) CGPoint filteredDelta;
@property(readonly) CGPoint filteredVelocity;
@property(readonly, getter=isStretched) signed char stretched;
- (void)reset;
- (void)addDelta:(CGPoint)delta velocity:(CGPoint)velocity;
@end
