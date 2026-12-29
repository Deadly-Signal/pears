// SPDX-License-Identifier: MIT
#import <AppKit/NSImageView.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsImageViewImageKey;
static char PearsImageViewAlignmentKey;
static char PearsImageViewScalingKey;
static char PearsImageViewFrameStyleKey;

static unsigned long long PearsImageViewValue(id view, const void *key)
{
    NSNumber *number = objc_getAssociatedObject(view, key);
    return number == nil ? 0 : number.unsignedLongLongValue;
}

static void PearsSetImageViewValue(id view, const void *key,
                                   unsigned long long value)
{
    objc_setAssociatedObject(view, key, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSImageView

+ (instancetype)imageViewWithImage:(NSImage *)image
{
    NSImageView *view = [[self alloc] initWithFrame:NSZeroRect];
    view.image = image;
    return view;
}

- (NSImage *)image
{
    return objc_getAssociatedObject(self, &PearsImageViewImageKey);
}

- (void)setImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsImageViewImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (unsigned long long)imageAlignment
{
    return PearsImageViewValue(self, &PearsImageViewAlignmentKey);
}

- (void)setImageAlignment:(unsigned long long)alignment
{
    PearsSetImageViewValue(self, &PearsImageViewAlignmentKey, alignment);
    [self setNeedsDisplay:YES];
}

- (unsigned long long)imageScaling
{
    return PearsImageViewValue(self, &PearsImageViewScalingKey);
}

- (void)setImageScaling:(unsigned long long)scaling
{
    PearsSetImageViewValue(self, &PearsImageViewScalingKey, scaling);
    [self setNeedsDisplay:YES];
}

- (unsigned long long)imageFrameStyle
{
    return PearsImageViewValue(self, &PearsImageViewFrameStyleKey);
}

- (void)setImageFrameStyle:(unsigned long long)frameStyle
{
    PearsSetImageViewValue(self, &PearsImageViewFrameStyleKey, frameStyle);
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    NSImage *image = self.image;
    if (image == nil)
        return;

    NSRect source = NSMakeRect(0.0, 0.0, image.size.width, image.size.height);
    [image drawInRect:self.bounds
             fromRect:source
            operation:NSCompositeSourceOver
             fraction:1.0];
}

@end
