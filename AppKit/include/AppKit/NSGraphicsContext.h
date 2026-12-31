// SPDX-License-Identifier: MIT
#pragma once

#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <Foundation/NSObject.h>

// Minimal bridge around a borrowed Core Graphics context. The caller remains
// responsible for keeping the CGContextRef alive for this object's lifetime.
@interface NSGraphicsContext : NSObject
+ (NSGraphicsContext *)currentContext;
+ (void)setCurrentContext:(NSGraphicsContext *)context;
+ (NSGraphicsContext *)graphicsContextWithCGContext:(CGContextRef)context
                                            flipped:(signed char)flipped;
+ (NSGraphicsContext *)graphicsContextWithBitmapWidth:(NSUInteger)width
                                                height:(NSUInteger)height
                                      bitsPerComponent:(NSUInteger)bitsPerComponent
                                           bytesPerRow:(NSUInteger)bytesPerRow
                                             colorSpace:(CGColorSpaceRef)colorSpace
                                            bitmapInfo:(CGBitmapInfo)bitmapInfo;
+ (NSGraphicsContext *)_popGraphicsContext;
+ (void)_pushGraphicsContext:(NSGraphicsContext *)context;
+ (void)saveGraphicsState;
+ (void)restoreGraphicsState;

@property (nonatomic, readonly) CGContextRef CGContext;
@property (nonatomic, readonly, copy) NSDictionary *attributes;
@property (nonatomic, getter=isFlipped) signed char flipped;
@property (nonatomic) signed char shouldAntialias;
@property (nonatomic) unsigned long long imageInterpolation;
@property (nonatomic) CGPoint patternPhase;
@property (nonatomic) unsigned long long compositingOperation;
@property (nonatomic) long long colorRenderingIntent;

- (void)saveGraphicsState;
- (void)restoreGraphicsState;
- (void)flushGraphics;

// Internal construction entry point used by AppKit drawing backends.
- (instancetype)initWithCGContext:(CGContextRef)context;
@end
