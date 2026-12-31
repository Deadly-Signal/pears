// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>

@class NSArray;
@class NSColorSpace;
@class NSDictionary;

// Display geometry supplied by CoreGraphics, with a WindowServer fallback.
// Tahoe's private _state is 304 bytes at instance offset 0x8 (runtime encoding
// "?"). Keep this opaque 38-pointer storage: changing its type or size would
// lose the measured encoding/instance layout contract.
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
