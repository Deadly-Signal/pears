// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>

@class NSArray;
@class NSColorSpace;
@class NSDictionary;

// Display geometry supplied by CoreGraphics, with a WindowServer fallback.
// The opaque state preserves Tahoe's measured instance size and ivar offset.
// TODO: Tahoe records the 304-byte private state with unknown encoding "?".
// Clang cannot express that runtime encoding as a typed ivar; retain the
// measured 38-pointer storage to preserve the 312-byte instance and 0x8 offset.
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
