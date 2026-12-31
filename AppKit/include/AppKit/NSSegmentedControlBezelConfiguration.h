// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSAppearance;
@class NSColor;
@class NSFont;
@class NSUserInterfaceCompressionOptions;

@interface NSSegmentedControlBezelConfiguration : NSObject <NSCopying> {
@private
    signed char drawsBezel, isEnabled, isHighlighted, inToolbar, inTouchBar;
    signed char useSlidingStyle, useTextStyle, allowsRollover, hasAnyRollover;
    signed char wantsGroupRollover, animateChanges;
    NSAppearance *appearance;
    NSColor *selectedSegmentBezelColor;
    NSUserInterfaceCompressionOptions *compressibleOptions;
    NSFont *font;
    long long segmentStyle, segmentDistribution, layoutDirection;
    unsigned long long controlSize;
    long long presentationState, highlightedSegment, _borderShape;
}
@property (retain) NSAppearance *appearance;
@property (retain) NSColor *selectedSegmentBezelColor;
@property (retain) NSUserInterfaceCompressionOptions *compressibleOptions;
@property (retain) NSFont *font;
@property long long segmentStyle;
@property long long segmentDistribution;
@property long long layoutDirection;
@property unsigned long long controlSize;
@property long long presentationState;
@property long long borderShape;
@property long long highlightedSegment;
@property signed char drawsBezel;
@property signed char isEnabled;
@property signed char isHighlighted;
@property signed char inToolbar;
@property signed char inTouchBar;
@property signed char useSlidingStyle;
@property signed char useTextStyle;
@property signed char hasAnyRollover;
@property signed char allowsRollover;
@property signed char wantsGroupRollover;
@property signed char animateChanges;
@end
