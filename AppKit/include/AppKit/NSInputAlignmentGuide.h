// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>
#import <AppKit/NSView.h>

@protocol NSInputAlignmentGuide <NSObject>
- (NSArray *)referenceValues;
- (long long)guideType;
@end

@interface NSInputAlignmentGuide : NSObject <NSInputAlignmentGuide> {
@private
    long long _guideType;
    NSArray *_referenceValues;
}
+ (instancetype)guideWithType:(long long)type referenceValues:(NSArray *)values;
+ (NSArray<NSInputAlignmentGuide *> *)guidesBorderingRect:(NSRect)rect;
- (instancetype)initWithType:(long long)type referenceValues:(NSArray *)values;
@end
