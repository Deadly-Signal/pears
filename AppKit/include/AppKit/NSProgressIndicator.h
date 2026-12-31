// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSFont;
@class NSProgress;
@class NSColor;
@class NSProgressIndicatorConfiguration;

typedef NS_ENUM(NSInteger, NSProgressIndicatorStyle) {
    NSProgressIndicatorBarStyle = 0,
    NSProgressIndicatorSpinningStyle = 1
};

@interface NSProgressIndicator : NSView {
@private
    double _minimum;
    double _maximum;
    double _value;
    double _animationDelay;
    NSProgress *_observedProgress;
    NSFont *_font;
    id _systemColorsChangedNotificationToken;
    id _visualProvider;
    struct {
        unsigned int isSpinning : 1;
        unsigned int hideWhenStopped : 1;
        unsigned int controlTint : 3;
        unsigned int spinningTint : 2;
        unsigned int isHidden : 1;
        unsigned int isBezeled : 1;
    } _progressIndicatorFlags;
    NSProgressIndicatorConfiguration *_configuration;
}

- (instancetype)initWithFrame:(NSRect)frame;
- (void)startAnimation:(id)sender;
- (void)stopAnimation:(id)sender;
- (void)animate:(id)sender;
- (void)incrementBy:(double)delta;

/* Internal state queries exposed by Tahoe; animation means active indeterminate
 * animation, while effective hidden state also accounts for stopped policy. */
- (BOOL)_isAnimating;
- (BOOL)_isEffectivelyHidden;
/* Geometry used by determinate bar drawing, in the view's coordinate space. */
- (NSRect)_trackRect;
- (NSRect)_barRect;
- (NSPoint)_baselineOffsetsAtSize:(NSSize)size;
- (id)accessibilityRoleAttribute;
- (BOOL)accessibilityIsIgnored;
- (id)accessibilityValue;
- (id)accessibilityValueAttribute;
- (id)accessibilityMinValueAttribute;
- (id)accessibilityMaxValueAttribute;
- (id)accessibilityOrientationAttribute;
- (id)accessibilityAttributeNames;
- (BOOL)accessibilityIsValueAttributeSettable;
- (BOOL)accessibilityIsMinValueAttributeSettable;
- (BOOL)accessibilityIsMaxValueAttributeSettable;
- (BOOL)accessibilityIsOrientationAttributeSettable;

@property (nonatomic) double minValue;
@property (nonatomic) double maxValue;
@property (nonatomic) double doubleValue;
@property (nonatomic, getter=isIndeterminate) BOOL indeterminate;
@property (nonatomic) NSProgressIndicatorStyle style;
/* Controls stopped-state visibility; changes also take effect while running. */
@property (nonatomic, getter=isDisplayedWhenStopped) BOOL displayedWhenStopped;
@property (nonatomic) double animationDelay;
@property (nonatomic, getter=isBezeled) BOOL bezeled;
@property (nonatomic) BOOL usesThreadedAnimation;
@property (nonatomic) unsigned long long controlSize;
@property (nonatomic) unsigned long long controlTint;
@property (nonatomic) long long spinningTint;
@property (nonatomic, strong) NSProgress *observedProgress;
@property (nonatomic, strong) NSFont *font;
@property (nonatomic, strong) NSColor *roundDeterminateColor;
@property (nonatomic, readonly) NSSize intrinsicContentSize;

@end
