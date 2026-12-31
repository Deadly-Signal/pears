// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@interface _NSIntelligenceUIPlatterView : NSView {
@private
    signed char hasInteriorLight; signed char hasExteriorLight; signed char _isBordered;
    signed char indicatesIndeterminateProgress; signed char usesAudioLevels;
    double audioLevel; double _interiorLightFraction; double _exteriorLightFraction;
    double _borderFraction; double _indeterminateIndicatorFraction;
    NSView *interiorLightView; NSView *exteriorLightView; NSView *latencyLightView;
    NSView *fresnelView; NSView *_contentView; NSArray *shimmerViews;
}
@property signed char hasInteriorLight, hasExteriorLight, bordered;
@property signed char indicatesIndeterminateProgress, usesAudioLevels;
@property (nonatomic) signed char clipsToBounds;
@property (retain) NSView *contentView;
@property (nonatomic) double cornerRadius;
@property (nonatomic) double audioLevel;
@property double _interiorLightFraction, _exteriorLightFraction, _borderFraction, _indeterminateIndicatorFraction;
- (void)shimmer;
- (void)shimmerFromEdge:(NSUInteger)edge;
- (void)shimmerFromPoint:(NSPoint)point;
@end
