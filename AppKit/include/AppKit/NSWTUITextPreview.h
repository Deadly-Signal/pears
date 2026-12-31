// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <CoreGraphics/CGImage.h>
#import <CoreGraphics/CGColor.h>
#import <CoreGraphics/CGPath.h>
@interface _NSWTUITextPreview : NSObject {
@private
    CGImageRef _previewImage;
    CGColorRef _backgroundColor;
    CGPathRef _clippingPath;
    double _scale;
    CGRect _presentationFrame;
}
@property CGImageRef previewImage;
@property CGRect presentationFrame;
@property CGColorRef backgroundColor;
@property CGPathRef clippingPath;
@property double scale;
- (instancetype)initWithSnapshotImage:(CGImageRef)image presentationFrame:(CGRect)frame;
- (instancetype)initWithSnapshotImage:(CGImageRef)image presentationFrame:(CGRect)frame backgroundColor:(CGColorRef)color clippingPath:(CGPathRef)path scale:(double)scale;
@end
