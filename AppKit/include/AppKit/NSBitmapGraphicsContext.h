// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSGraphicsContext.h>
@class NSBitmapImageRep;
@interface NSWindowGraphicsContext : NSGraphicsContext {
@private
    void *_windowContextReserved[2];
}
@end

@interface NSBitmapGraphicsContext : NSWindowGraphicsContext {
@private
    NSBitmapImageRep *_imageRep;
    struct { unsigned int _isFlipped:1; unsigned int _isDrawingToScreen:1;
        unsigned int _unused:30; } _bgcFlags;
}
- (instancetype)_initWithBitmapImageRep:(NSBitmapImageRep *)rep;
- (CGImageRef)retainedCGImage;
@property (readonly, getter=isDrawingToScreen) BOOL drawingToScreen;
@end
