// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>
NS_ASSUME_NONNULL_BEGIN
@interface NSHitTestContext : NSObject {
@private NSPoint _point; double _radius;
}
+ (instancetype)contextWithPoint:(NSPoint)point radius:(double)radius;
- (instancetype)initWithPoint:(NSPoint)point radius:(double)radius;
@property (readonly) NSPoint point;
@property (readonly) double radius;
- (BOOL)containsPoint:(NSPoint)point;
- (BOOL)intersectsRect:(NSRect)rect;
@end
NS_ASSUME_NONNULL_END
