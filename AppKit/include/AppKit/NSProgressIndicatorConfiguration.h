// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>

@class NSColor;

@interface NSProgressIndicatorConfiguration : NSObject <NSCopying, NSCoding> {
@private
    signed char _usesThreadedAnimation;
    signed char _indeterminate;
    signed char _backgroundEmphasized;
    double _progress;
    unsigned long long _controlSize;
    unsigned long long _style;
    NSColor *_roundDeterminateColor;
}
@property (nonatomic) double progress;
@property (nonatomic) unsigned long long controlSize;
@property (nonatomic) unsigned long long style;
@property (nonatomic) signed char usesThreadedAnimation;
@property (nonatomic, getter=isIndeterminate) signed char indeterminate;
@property (nonatomic, getter=isBackgroundEmphasized) signed char backgroundEmphasized;
@property (nonatomic, retain) NSColor *roundDeterminateColor;

/* Compatibility conveniences stored outside the measured Tahoe ivar layout. */
@property (nonatomic) double minValue;
@property (nonatomic) double maxValue;
@property (nonatomic) double value;
@property (nonatomic) double estimatedDuration;
@property (nonatomic, getter=isDisplayedWhenStopped) signed char displayedWhenStopped;
@property (nonatomic) unsigned long long barStyle;
@property (nonatomic, getter=isSpinning) signed char spinning;
@end
