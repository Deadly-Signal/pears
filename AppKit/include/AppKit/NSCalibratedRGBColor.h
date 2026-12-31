// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSColor.h>

@interface NSCalibratedRGBColor : NSColor {
@private
    double redComponent;
    double greenComponent;
    double blueComponent;
    double alphaComponent;
    struct CGColor *_cachedCGColor;
}
- (instancetype)initWithRed:(double)red green:(double)green blue:(double)blue alpha:(double)alpha;
@end

@interface NSCachedRGBColor : NSCalibratedRGBColor
@end
