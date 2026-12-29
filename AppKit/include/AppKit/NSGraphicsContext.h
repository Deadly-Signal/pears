// SPDX-License-Identifier: MIT
#pragma once

#import <CoreGraphics/CGContext.h>
#import <Foundation/NSObject.h>

// Minimal bridge around a borrowed Core Graphics context. The caller remains
// responsible for keeping the CGContextRef alive for this object's lifetime.
@interface NSGraphicsContext : NSObject
+ (NSGraphicsContext *)currentContext;
+ (void)setCurrentContext:(NSGraphicsContext *)context;

@property (nonatomic, readonly) CGContextRef CGContext;

// Internal construction entry point used by AppKit drawing backends.
- (instancetype)initWithCGContext:(CGContextRef)context;
@end
