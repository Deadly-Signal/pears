// SPDX-License-Identifier: MIT
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>
#import <math.h>

@implementation NSImage

- (instancetype)initWithSize:(NSSize)size
{
    self = [super init];
    if (self != nil)
        self.size = size;
    return self;
}

- (NSString *)name { return _name; }

- (BOOL)setName:(NSString *)name
{
    _name = [name copy];
    return YES;
}

- (NSSize)size { return _size; }

- (void)setSize:(NSSize)size
{
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width < 0.0 || size.height < 0.0)
        return;
    _size = size;
    _flags.sizeWasExplicitlySet = 1;
}

- (NSColor *)backgroundColor { return _backgroundColor; }

- (void)setBackgroundColor:(NSColor *)color
{
    _backgroundColor = [color copy];
}

- (BOOL)isValid
{
    return isfinite(_size.width) && isfinite(_size.height) &&
           _size.width >= 0.0 && _size.height >= 0.0;
}

- (void)drawInRect:(NSRect)rect
          fromRect:(NSRect)fromRect
         operation:(NSCompositingOperation)operation
          fraction:(double)fraction
{
    (void)fromRect;
    if (_backgroundColor == nil || !isfinite(fraction) || fraction <= 0.0)
        return;

    NSGraphicsContext *graphics = [NSGraphicsContext currentContext];
    CGContextRef context = graphics.CGContext;
    if (context == NULL)
        return;

    double alpha = fraction > 1.0 ? 1.0 : fraction;
    CGContextSaveGState(context);
    CGContextSetAlpha(context, alpha);
    [_backgroundColor setFill];
    NSRectFillUsingOperation(rect, operation);
    CGContextRestoreGState(context);
}

@end
