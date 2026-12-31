// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSAffineTransform.h>
#import <CoreGraphics/CGAffineTransform.h>

@class NSBezierPath;

NS_ASSUME_NONNULL_BEGIN

// AppKit's drawing/CoreGraphics additions on Foundation's NSAffineTransform
// class. The class itself is provided by Foundation and is not redeclared.
@interface NSAffineTransform (NSAppKitAdditions)
+ (NSAffineTransform *)transformWithCGAffineTransform:(CGAffineTransform)transform;
@property (readonly) CGAffineTransform CGAffineTransform;
- (void)setCGAffineTransform:(CGAffineTransform)transform;
@property (readonly, getter=isIdentity) BOOL identity;
@property (readonly, getter=isRectilinear) BOOL rectilinear;
@property (readonly, getter=isSingular) BOOL singular;
- (void)reset;
- (void)set;
- (void)concat;
- (NSPoint)inverseTransformPoint:(NSPoint)point;
- (NSSize)inverseTransformSize:(NSSize)size;
- (NSRect)inverseTransformRect:(NSRect)rect;
- (NSRect)transformRect:(NSRect)rect;
- (nullable NSBezierPath *)transformBezierPath:(NSBezierPath *)path;
@end

NS_ASSUME_NONNULL_END
