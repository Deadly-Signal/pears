// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>

@class NSArray;
@class NSColorSpace;
@class NSDictionary;

// Display geometry supplied by CoreGraphics, with a WindowServer fallback.
// The opaque state preserves Tahoe's measured instance size and ivar offset.
// TODO: The Tahoe reference records no usable encoding for this 304-byte
// private state; preserve its layout without claiming a reconstructed type.
@interface NSScreen : NSObject {
@private
    void *_state[38];
}
+ (NSArray *)screens;
+ (instancetype)mainScreen;
+ (instancetype)deepestScreen;
@property (nonatomic, readonly) int depth;
@property (nonatomic, readonly) NSRect frame;
@property (nonatomic, readonly) NSRect visibleFrame;
@property (nonatomic, readonly) double backingScaleFactor;
@property (nonatomic, readonly, strong) NSColorSpace *colorSpace;
@property (nonatomic, readonly, copy) NSDictionary *deviceDescription;
- (NSRect)convertRectToBacking:(NSRect)rect;
- (NSRect)convertRectFromBacking:(NSRect)rect;
- (NSRect)convertRectToScreen:(NSRect)rect;
- (NSRect)convertRectFromScreen:(NSRect)rect;
- (NSRect)backingAlignedRect:(NSRect)rect options:(NSUInteger)options;
- (NSRect)auxiliaryTopLeftArea;
- (NSRect)auxiliaryTopRightArea;
- (NSInteger)screenNumber;
@end
