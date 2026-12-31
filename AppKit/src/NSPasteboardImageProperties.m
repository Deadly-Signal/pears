// SPDX-License-Identifier: MIT
#import <AppKit/NSPasteboardImageProperties.h>
#import <Foundation/NSString.h>
@implementation NSPasteboardImageProperties
@synthesize pixelSize=_pixelSize,resolution=_resolution,orientation=_orientation,bitsPerPixel=_bitsPerPixel,hasAlpha=_hasAlpha;
- (instancetype)init{self=[super init];if(self){_pixelSize=NSZeroSize;_resolution=NSZeroPoint;}return self;}
- (NSString *)debugDescription{return [NSString stringWithFormat:@"<NSPasteboardImageProperties size=%@ resolution=%@ orientation=%u bitsPerPixel=%llu alpha=%d>",NSStringFromSize(_pixelSize),NSStringFromPoint(_resolution),_orientation,_bitsPerPixel,_hasAlpha];}
@end
