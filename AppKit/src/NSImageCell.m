// SPDX-License-Identifier: MIT
#import <AppKit/NSImageCell.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>
#import <math.h>

static NSRect PearsImageCellInset(NSRect rect, double amount)
{
    rect.origin.x += amount;
    rect.origin.y += amount;
    rect.size.width = fmax(0.0, rect.size.width - 2.0 * amount);
    rect.size.height = fmax(0.0, rect.size.height - 2.0 * amount);
    return rect;
}

static NSRect PearsImageCellDestination(NSRect bounds, NSSize size,
                                        unsigned long long scaling,
                                        unsigned long long alignment)
{
    if (size.width <= 0.0 || size.height <= 0.0 ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0)
        return NSZeroRect;
    NSRect result = bounds;
    if (scaling != NSImageScaleAxesIndependently) {
        double ratio = fmin(bounds.size.width / size.width,
                            bounds.size.height / size.height);
        if (scaling == NSImageScaleProportionallyDown)
            ratio = fmin(1.0, ratio);
        result.size = NSMakeSize(size.width * ratio, size.height * ratio);
    }
    result.origin.x = bounds.origin.x + (bounds.size.width - result.size.width) / 2.0;
    result.origin.y = bounds.origin.y + (bounds.size.height - result.size.height) / 2.0;
    if (alignment == NSImageAlignLeft || alignment == NSImageAlignTopLeft ||
        alignment == NSImageAlignBottomLeft)
        result.origin.x = bounds.origin.x;
    else if (alignment == NSImageAlignRight || alignment == NSImageAlignTopRight ||
             alignment == NSImageAlignBottomRight)
        result.origin.x = NSMaxX(bounds) - result.size.width;
    if (alignment == NSImageAlignTop || alignment == NSImageAlignTopLeft ||
        alignment == NSImageAlignTopRight)
        result.origin.y = NSMaxY(bounds) - result.size.height;
    else if (alignment == NSImageAlignBottom || alignment == NSImageAlignBottomLeft ||
             alignment == NSImageAlignBottomRight)
        result.origin.y = bounds.origin.y;
    return result;
}

@implementation NSImageCell

// TODO: Apply symbol configuration, animated-image frames, and tint when the
// corresponding image rendering APIs are available.
- (instancetype)initImageCell:(NSImage *)image
{
    self = [super initTextCell:@""];
    if (self != nil) {
        _icFlags.scaling = NSImageScaleProportionallyDown;
        _icFlags.alignment = NSImageAlignCenter;
        self.image = image;
    }
    return self;
}

- (NSImage *)image { return _specializedImage ?: super.image; }
- (void)setImage:(NSImage *)image
{
    _specializedImage = image;
    [super setImage:image];
}

- (unsigned long long)imageAlignment { return _icFlags.alignment; }
- (void)setImageAlignment:(unsigned long long)value
{
    _icFlags.alignment = value <= NSImageAlignRight ? (unsigned int)value :
        NSImageAlignCenter;
}
- (unsigned long long)imageScaling { return _icFlags.scaling; }
- (void)setImageScaling:(unsigned long long)value
{
    _icFlags.scaling = value <= NSImageScaleProportionallyUpOrDown ?
        (unsigned int)value : NSImageScaleProportionallyDown;
}
- (unsigned long long)imageFrameStyle { return _icFlags.frameStyle; }
- (void)setImageFrameStyle:(unsigned long long)value
{
    _icFlags.frameStyle = value <= NSImageFrameButton ? (unsigned int)value :
        NSImageFrameNone;
}
- (signed char)animates { return _icFlags.animates ? 1 : 0; }
- (void)setAnimates:(signed char)value { _icFlags.animates = value != 0; }

- (NSRect)imageRectForBounds:(NSRect)bounds
{
    double inset = _icFlags.frameStyle == NSImageFramePhoto ? 4.0 :
        (_icFlags.frameStyle == NSImageFrameNone ? 0.0 : 2.0);
    NSRect content = PearsImageCellInset(bounds, inset);
    return PearsImageCellDestination(content, self.image.size, _icFlags.scaling,
                                     _icFlags.alignment);
}
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSImageCell *copy = [[NSImageCell alloc] initImageCell:self.image];
    copy.imageAlignment = self.imageAlignment;
    copy.imageScaling = self.imageScaling;
    copy.imageFrameStyle = self.imageFrameStyle;
    return copy;
}

- (NSSize)cellSize { return self.image.size; }
- (NSSize)cellSizeForBounds:(NSRect)bounds
{
    (void)bounds;
    NSSize size = self.image.size;
    if (_icFlags.frameStyle == NSImageFramePhoto) {
        size.width += 8.0;
        size.height += 8.0;
    } else if (_icFlags.frameStyle != NSImageFrameNone) {
        size.width += 4.0;
        size.height += 4.0;
    }
    return size;
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    (void)view;
    [self drawInteriorWithFrame:frame inView:view];
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    (void)view;
    if (_icFlags.frameStyle != NSImageFrameNone) {
        CGContextRef context = [NSGraphicsContext currentContext].CGContext;
        if (context != NULL && frame.size.width > 0.0 && frame.size.height > 0.0) {
            NSRect border = NSInsetRect(frame, 0.5, 0.5);
            CGFloat gray = _icFlags.frameStyle == NSImageFramePhoto ? 0.30 : 0.48;
            if (_icFlags.frameStyle == NSImageFramePhoto) {
                CGContextSetRGBFillColor(context, 0.92, 0.92, 0.92, 1.0);
                CGContextFillRect(context, NSInsetRect(frame, 1.0, 1.0));
            }
            CGContextSetRGBStrokeColor(context, gray, gray, gray, 1.0);
            CGContextSetLineWidth(context, 1.0);
            CGContextStrokeRect(context, border);
        }
    }
    NSImage *image = self.image;
    if (image != nil)
        [image drawInRect:[self imageRectForBounds:frame] fromRect:NSZeroRect
                operation:NSCompositeSourceOver fraction:1.0];
}

@end
