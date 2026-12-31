// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSColor.h>
#import <AppKit/NSColorSpace.h>

@interface NSColorSpaceColor : NSColor {
@private
    NSColorSpace *colorSpace;
    struct CGColor *_cachedCGColor;
    long long numComponents;
    double _headroom;
    double components[0];
}
- (instancetype)initWithColorSpace:(NSColorSpace *)space components:(const double *)values count:(long long)count;
- (instancetype)colorByApplyingContentHeadroom:(double)headroom;
@property (nonatomic, readonly) double contentHeadroom;
@end
