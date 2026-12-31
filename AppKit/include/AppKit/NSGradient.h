// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSBezierPath.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSColorSpace.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@interface NSGradient : NSObject <NSCopying, NSSecureCoding, NSCoding> {
@private
    NSArray *_colors;
    NSArray *_locations;
    NSColorSpace *_colorSpace;
}
+ (BOOL)supportsSecureCoding;
- (instancetype)initWithStartingColor:(NSColor *)startingColor
                           endingColor:(NSColor *)endingColor;
- (instancetype)initWithColors:(NSArray *)colors;
- (instancetype)initWithColorsAndLocations:(NSColor *)firstColor, ...;
- (instancetype)initWithColors:(NSArray *)colors
                   atLocations:(const CGFloat *)locations
                     colorSpace:(NSColorSpace *)colorSpace;
- (NSColorSpace *)colorSpace;
- (long long)numberOfColorStops;
- (void)getColor:(NSColor **)color location:(CGFloat *)location atIndex:(long long)index;
- (NSColor *)interpolatedColorAtLocation:(CGFloat)location;
- (void)drawInRect:(NSRect)rect angle:(CGFloat)angle;
- (void)drawInRect:(NSRect)rect relativeCenterPosition:(NSPoint)position;
- (void)drawInBezierPath:(NSBezierPath *)path angle:(CGFloat)angle;
- (void)drawInBezierPath:(NSBezierPath *)path relativeCenterPosition:(NSPoint)position;
- (void)drawFromPoint:(NSPoint)startPoint toPoint:(NSPoint)endPoint
              options:(NSUInteger)options;
- (void)drawFromCenter:(NSPoint)startCenter radius:(CGFloat)startRadius
              toCenter:(NSPoint)endCenter radius:(CGFloat)endRadius
               options:(NSUInteger)options;
- (struct CGGradient *)CGGradient;
- (instancetype)initWithCoder:(NSCoder *)coder;
- (void)encodeWithCoder:(NSCoder *)coder;
@end
