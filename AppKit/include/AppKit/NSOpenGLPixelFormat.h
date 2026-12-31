// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSData.h>
#import <Foundation/NSArray.h>

typedef unsigned int NSOpenGLPixelFormatAttribute;
typedef unsigned int NSOpenGLPixelFormatAttributeValue;

enum {
    NSOpenGLPFAAllRenderers = 1,
    NSOpenGLPFATripleBuffer = 3,
    NSOpenGLPFADoubleBuffer = 5,
    NSOpenGLPFAColorSize = 8,
    NSOpenGLPFAAlphaSize = 11,
    NSOpenGLPFADepthSize = 12,
    NSOpenGLPFAStencilSize = 13,
    NSOpenGLPFAAccumSize = 14,
    NSOpenGLPFAMinimumPolicy = 51,
    NSOpenGLPFAMaximumPolicy = 52,
    NSOpenGLPFAOffScreen = 53,
    NSOpenGLPFAFullScreen = 54,
    NSOpenGLPFASampleBuffers = 55,
    NSOpenGLPFASamples = 56,
    NSOpenGLPFAAuxBuffers = 7,
    NSOpenGLPFAAccelerated = 73,
    NSOpenGLPFAWindow = 80,
    NSOpenGLPFAMultiScreen = 81,
    NSOpenGLPFAStereo = 6,
    NSOpenGLPFAAllowOfflineRenderers = 96,
    NSOpenGLPFAOpenGLProfile = 99,
    NSOpenGLProfileVersionLegacy = 0x1000,
    NSOpenGLProfileVersion3_2Core = 0x3200,
    NSOpenGLProfileVersion4_1Core = 0x4100
};

struct _CGLPixelFormatObject;

@interface NSOpenGLPixelFormat : NSObject <NSCoding> {
@private
    struct _CGLPixelFormatObject *_CGLPixelFormat;
}
+ (instancetype)openGLPixelFormatWithCGLPixelFormatObj:(struct _CGLPixelFormatObject *)object;
- (instancetype)init;
- (instancetype)initWithAttributes:(const NSOpenGLPixelFormatAttribute *)attributes;
- (instancetype)initWithCGLPixelFormatObj:(struct _CGLPixelFormatObject *)object;
- (instancetype)initWithData:(NSData *)data;
- (struct _CGLPixelFormatObject *)CGLPixelFormatObj;
- (int)numberOfVirtualScreens;
- (void)getValues:(int *)values forAttribute:(NSOpenGLPixelFormatAttribute)attribute forVirtualScreen:(int)screen;
- (NSArray *)attributes;
- (void)setAttributes:(NSArray *)attributes;
@end
