// SPDX-License-Identifier: MIT
#import <AppKit/NSBitmapGraphicsContext.h>
#import <AppKit/NSBitmapImageRep.h>

@implementation NSWindowGraphicsContext
@end

@implementation NSBitmapGraphicsContext
- (instancetype)_initWithBitmapImageRep:(NSBitmapImageRep *)rep
{
    if (rep == nil || rep.isPlanar || rep.bitmapData == NULL || rep.pixelsWide <= 0 ||
        rep.pixelsHigh <= 0)
        return nil;
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    if (colorSpace == NULL)
        return nil;
    CGContextRef bitmap = CGBitmapContextCreate(rep.bitmapData,
        (size_t)rep.pixelsWide, (size_t)rep.pixelsHigh, 8,
        (size_t)rep.bytesPerRow, colorSpace,
        kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(colorSpace);
    if (bitmap == NULL)
        return nil;
    self = [super initWithCGContext:bitmap];
    if (self != nil) {
        _imageRep = rep;
    } else {
        CGContextRelease(bitmap);
    }
    return self;
}
- (void)dealloc
{
    CGContextRef context = self.CGContext;
    if (context != NULL)
        CGContextRelease(context);
}
- (CGImageRef)retainedCGImage
{
    CGContextRef context = self.CGContext;
    return context == NULL ? NULL : CGBitmapContextCreateImage(context);
}
- (BOOL)isDrawingToScreen { return _bgcFlags._isDrawingToScreen != 0; }
- (BOOL)isFlipped
{
    return _bgcFlags._isFlipped != 0;
}
- (void)setFlipped:(signed char)flipped
{
    _bgcFlags._isFlipped = flipped != 0 ? 1U : 0U;
    [super setFlipped:flipped];
}
@end
