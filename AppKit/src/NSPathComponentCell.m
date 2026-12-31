// SPDX-License-Identifier: MIT
#import <AppKit/NSPathComponentCell.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>
#import <math.h>

@implementation NSPathComponentCell

+ (NSSize)_iconSizeForControlSize:(unsigned long long)size
{
    switch (size) {
    case 1: return NSMakeSize(16.0, 16.0);
    case 2: return NSMakeSize(12.0, 12.0);
    default: return NSMakeSize(18.0, 18.0);
    }
}

- (instancetype)initTextCell:(NSString *)string
{
    self = [super initTextCell:string];
    if (self != nil) {
        _minWidth = 28.0;
        _fullWidth = 28.0;
        _currentWidth = 28.0;
        _resizedWidth = 28.0;
        _flags.shouldDrawArrow = 1;
    }
    return self;
}

- (instancetype)initImageCell:(NSImage *)image
{
    self = [super initTextCell:@""];
    if (self != nil) {
        _minWidth = 28.0;
        _fullWidth = 28.0;
        _currentWidth = 28.0;
        _resizedWidth = 28.0;
        self.image = image;
        _flags.shouldDrawArrow = 1;
    }
    return self;
}

- (NSImage *)image { return _componentImage; }
- (void)setImage:(NSImage *)image
{
    _componentImage = image;
    _originalImage = image;
}
- (NSURL *)URL { return _url; }
- (void)setURL:(NSURL *)url { _url = [url copy]; }
- (double)_minWidth { return _minWidth; }
- (double)_fullWidth
{
    double titleWidth = [super cellSize].width;
    NSSize icon = [self _iconSize];
    _fullWidth = fmax(_minWidth, titleWidth + ( _componentImage == nil ? 20.0 : icon.width + 25.0));
    return _fullWidth;
}
- (double)_resizedWidth { return _resizedWidth; }
- (void)_setResizedWidth:(double)width
{
    _resizedWidth = isfinite(width) ? fmax(_minWidth, width) : _minWidth;
}
- (double)_currentWidth { return _currentWidth; }
- (void)_setCurrentWidth:(double)width
{
    _currentWidth = isfinite(width) ? fmax(0.0, width) : 0.0;
}
- (BOOL)_drawsAsNavigationBar { return _flags.drawsAsNavigationBar != 0; }
- (void)_setDrawsAsNavigationBar:(BOOL)value { _flags.drawsAsNavigationBar = value; }
- (BOOL)_isFirstItem { return _flags.isFirstItem != 0; }
- (void)_setIsFirstItem:(BOOL)value { _flags.isFirstItem = value; }
- (BOOL)_isLastItem { return _flags.isLastItem != 0; }
- (void)_setIsLastItem:(BOOL)value { _flags.isLastItem = value; }
- (BOOL)_isDropTarget { return _flags.isDropTarget != 0; }
- (void)_setIsDropTarget:(BOOL)value { _flags.isDropTarget = value; }
- (BOOL)_shouldDrawArrow { return _flags.shouldDrawArrow != 0; }
- (void)_setShouldDrawArrow:(BOOL)value { _flags.shouldDrawArrow = value; }
- (void)_setShouldDrawArrowYes { _flags.shouldDrawArrow = 1; }
- (NSSize)_iconSize { return [[self class] _iconSizeForControlSize:0]; }

- (NSRect)imageRectForBounds:(NSRect)bounds
{
    NSSize size = _componentImage.size;
    if (_componentImage == nil || size.width <= 0.0 || size.height <= 0.0)
        return NSZeroRect;
    NSSize maximum = [self _iconSize];
    double scale = fmin(maximum.width / size.width, maximum.height / size.height);
    size = NSMakeSize(size.width * scale, size.height * scale);
    return NSMakeRect(bounds.origin.x + 5.0,
        bounds.origin.y + (bounds.size.height - size.height) * 0.5,
        size.width, size.height);
}

- (NSRect)titleRectForBounds:(NSRect)bounds
{
    return [self titleRectForBounds:bounds imageRect:[self imageRectForBounds:bounds]];
}

- (NSRect)titleRectForBounds:(NSRect)bounds imageRect:(NSRect)imageRect
{
    double left = imageRect.size.width > 0.0 ? NSMaxX(imageRect) + 4.0 : bounds.origin.x + 8.0;
    double right = _flags.shouldDrawArrow ? 12.0 : 5.0;
    return NSMakeRect(left, bounds.origin.y, fmax(0.0, NSMaxX(bounds) - left - right),
                      bounds.size.height);
}

- (NSSize)cellSizeForBounds:(NSRect)bounds
{
    NSSize size = [super cellSizeForBounds:bounds];
    size.width = fmin([self _fullWidth], fmax(0.0, bounds.size.width));
    return size;
}

- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view
{
    (void)view;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;
    CGContextSaveGState(context);
    CGContextClipToRect(context, CGRectMake(frame.origin.x, frame.origin.y,
                                            frame.size.width, frame.size.height));
    [self drawInteriorWithFrame:frame inView:view];
    CGContextRestoreGState(context);
}

- (void)drawInteriorWithFrame:(NSRect)frame inView:(NSView *)view
{
    NSRect imageRect = [self imageRectForBounds:frame];
    if (_componentImage != nil && imageRect.size.width > 0.0)
        [_componentImage drawInRect:imageRect fromRect:NSZeroRect
                 operation:NSCompositeSourceOver fraction:1.0];
    NSRect titleRect = [self titleRectForBounds:frame imageRect:imageRect];
    [super drawInteriorWithFrame:titleRect inView:view];
    // TODO: Replace generic text/image treatment with Tahoe's private arrow artwork.
}

@end
