// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

struct _CGLPBufferObject;

@interface NSOpenGLPixelBuffer : NSObject {
@private
    struct _CGLPBufferObject *_CGLPBuffer;
}
+ (instancetype)openGLPixelBufferWithCGLPBufferObj:(struct _CGLPBufferObject *)object;
- (instancetype)initWithCGLPBufferObj:(struct _CGLPBufferObject *)object;
- (instancetype)initWithTextureTarget:(unsigned int)target textureInternalFormat:(unsigned int)format textureMaxMipMapLevel:(int)level pixelsWide:(int)wide pixelsHigh:(int)high;
- (struct _CGLPBufferObject *)CGLPBufferObj;
- (int)pixelsWide;
- (int)pixelsHigh;
- (unsigned int)textureTarget;
- (unsigned int)textureInternalFormat;
- (int)textureMaxMipMapLevel;
@end
