// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>
NS_ASSUME_NONNULL_BEGIN
@interface NSRectSet : NSObject <NSCopying, NSSecureCoding>
- (void)addRect:(NSRect)rect;
- (void)removeRect:(NSRect)rect;
@property (readonly) NSRect bounds;
- (BOOL)containsPoint:(NSPoint)point;
- (BOOL)intersectsRect:(NSRect)rect;
- (NSArray *)rects;
@end
NS_ASSUME_NONNULL_END
