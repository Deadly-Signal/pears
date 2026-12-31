// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSGeometry.h>
@class NSCoder, NSMutableDictionary, NSImage;
typedef struct {
    long long value;
    signed char highlighted;
    signed char enabled;
    signed char selected;
} NSButtonState;
@interface NSButtonImageSource : NSObject <NSCoding, NSCopying> {
@private
    NSMutableDictionary *_buttonImages;
    NSSize _imageSize;
    NSSize _focusRingImageSize;
    struct { unsigned int hasAlpha:1; unsigned int fullEncoding:1; unsigned int reserved:30; } _bisFlags;
}
@property (readonly) NSSize imageSize;
+ (instancetype)buttonImageSourceWithName:(id)name;
+ (instancetype)sharedCheckButtonSource;
+ (instancetype)sharedRadioButtonSource;
+ (instancetype)sharedTriangleLeftButtonSource;
+ (instancetype)sharedTriangleRightButtonSource;
- (NSImage *)imageForState:(NSButtonState)state;
- (BOOL)useDisabledEffectForState:(NSButtonState)state;
- (BOOL)useHighlightEffectForState:(NSButtonState)state;
- (id)name;
@end
