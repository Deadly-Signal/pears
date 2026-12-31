// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSInputAlignmentGuide.h>

@interface _NSInputAlignmentGuide : NSObject {
@private
    id<NSInputAlignmentGuide> _guide;
    long long _guideType;
    NSArray *_referenceValues;
    long long _representativeIndex;
}
- (NSArray *)referenceValues;
- (NSPoint)pointValueAtIndex:(NSUInteger)index;
- (double)xDoubleValueAtIndex:(NSUInteger)index;
- (double)yDoubleValueAtIndex:(NSUInteger)index;
- (BOOL)isEqual:(id)object;
@end
