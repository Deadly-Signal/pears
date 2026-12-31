// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSImageRep.h>
@class CIImage;
@interface NSCIImageRep : NSImageRep {
@private
    CIImage *_ciImage;
}
+ (instancetype)imageRepWithCIImage:(CIImage *)image;
- (instancetype)initWithCIImage:(CIImage *)image;
@property (readonly) CIImage *CIImage;
- (BOOL)_isValid;
@end
