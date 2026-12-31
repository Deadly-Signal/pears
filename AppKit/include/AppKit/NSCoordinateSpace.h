// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>
NS_ASSUME_NONNULL_BEGIN
@interface NSCoordinateSpace : NSObject {
@private
    // Tahoe exposes an opaque 88-byte payload at offset 8.
    unsigned char coordinateSpace[88];
}
+ (instancetype)coordinateSpaceWithBackingScaleFactor:(CGFloat)factor bounds:(NSRect)bounds flipped:(BOOL)flipped;
@property (readonly) NSRect bounds;
@property (readonly, getter=isFlipped) BOOL flipped;
@property (readonly) CGFloat backingScaleFactor;
- (NSRect)convertRectToBacking:(NSRect)rect;
- (NSRect)convertRectFromBacking:(NSRect)rect;
- (NSSize)convertSizeToBacking:(NSSize)size;
- (NSRect)backingAlignedRect:(NSRect)rect options:(NSUInteger)options;
@end
NS_ASSUME_NONNULL_END
