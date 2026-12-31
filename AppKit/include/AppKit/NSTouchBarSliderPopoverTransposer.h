// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSTouchBarPressAndHoldTransposer.h>
@class NSSlider, NSTimer;
@interface NSTouchBarSliderPopoverTransposer : NSTouchBarPressAndHoldTransposer {
    double _lastXLocation, _initialDoubleValue;
    NSSlider *_slider; NSTimer *_continuationTimer;
    double _continuationTimeout; long long _continuationBehavior; signed char _touchMoved;
}
@property (retain) NSSlider *slider;
@property long long continuationBehavior;
@property double continuationTimeout;
- (instancetype)initWithDestinationSlider:(NSSlider *)slider;
@end
