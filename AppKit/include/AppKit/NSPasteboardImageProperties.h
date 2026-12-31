// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@interface NSPasteboardImageProperties : NSObject {
@private
    NSSize _pixelSize;
    NSPoint _resolution;
    unsigned int _orientation;
    unsigned long long _bitsPerPixel;
    BOOL _hasAlpha;
}
@property NSSize pixelSize;
@property NSPoint resolution;
@property unsigned int orientation;
@property unsigned long long bitsPerPixel;
@property BOOL hasAlpha;
@end
