// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>

@class NSArray;
@class NSColorSpace;
@class NSDictionary;

// Display geometry supplied by CoreGraphics, with a WindowServer fallback.
// Tahoe's private _state is 304 bytes at instance offset 0x8 and carries an
// empty Objective-C type encoding. Clang emits no encoding for an oversized
// _BitInt, so this declaration reproduces both the measured layout (304
// bytes, 8-byte alignment at offset 0x8) and Tahoe's opaque type string.
// Do not replace it with a pointer array: that would change the encoding.
@interface NSScreen : NSObject {
@private
#if defined(__BITINT_MAXWIDTH__) && __BITINT_MAXWIDTH__ >= 2432
    _BitInt(2432) _state;
#else
    struct {
        unsigned char bytes[304];
    } _state;
#endif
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
