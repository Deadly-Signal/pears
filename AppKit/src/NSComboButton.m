// SPDX-License-Identifier: MIT
#import <AppKit/NSComboButton.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSCell.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsComboButtonControlSizeKey;
@implementation NSComboButton
+ (instancetype)comboButtonWithTitle:(NSString *)title menu:(NSMenu *)menu
                               target:(id)target action:(SEL)action
{
    return [self comboButtonWithTitle:title image:nil menu:menu target:target action:action];
}
+ (instancetype)comboButtonWithImage:(NSImage *)image menu:(NSMenu *)menu
                               target:(id)target action:(SEL)action
{
    return [self comboButtonWithTitle:nil image:image menu:menu target:target action:action];
}
+ (instancetype)comboButtonWithTitle:(NSString *)title image:(NSImage *)image
                                menu:(NSMenu *)menu target:(id)target action:(SEL)action
{
    NSComboButton *button = [[self alloc] initWithFrame:NSZeroRect];
    button.title = title;
    button.image = image;
    button.menu = menu;
    button.target = target;
    button.action = action;
    return button;
}
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _imageScaling = NSImageScaleProportionallyDown;
        _title = [@"" copy];
        self.enabled = YES;
    }
    return self;
}
- (NSString *)title { return _title ?: @""; }
- (void)setTitle:(NSString *)title { _title = [title copy] ?: @""; [self setNeedsDisplay:YES]; }
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)image { _image = image; [self setNeedsDisplay:YES]; }
- (unsigned long long)imageScaling { return _imageScaling; }
- (void)setImageScaling:(unsigned long long)scaling { _imageScaling = scaling; [self setNeedsDisplay:YES]; }
- (NSMenu *)menu { return _comboButtonMenu; }
- (void)setMenu:(NSMenu *)menu { _comboButtonMenu = menu; }
- (long long)style { return _style; }
- (void)setStyle:(long long)style { _style = style; [self setNeedsDisplay:YES]; }
- (NSUInteger)controlSize
{
    return [objc_getAssociatedObject(self, &PearsComboButtonControlSizeKey) unsignedIntegerValue];
}
- (void)setControlSize:(NSUInteger)size
{
    objc_setAssociatedObject(self, &PearsComboButtonControlSizeKey, @(size),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (void)performClick:(id)sender
{
    [super performClick:sender];
    if (_comboButtonMenu != nil)
        [_comboButtonMenu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, NSHeight(self.bounds))
                                inView:self];
}
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL)
        return;
    NSRect bounds = self.bounds;
    [[NSColor controlBackgroundColor] setFill];
    CGContextFillRect(context, bounds);
    [[NSColor colorWithCalibratedWhite:0.55 alpha:1.0] setStroke];
    CGContextStrokeRect(context, NSInsetRect(bounds, 0.5, 0.5));
    // TODO: Replace generic split-button sizing/arrow artwork with Tahoe's
    // segmented metrics and CoreUI variant when that backend is available.
    CGFloat arrowWidth = 22.0;
    NSRect content = NSMakeRect(NSMinX(bounds) + 5.0, NSMinY(bounds) + 3.0,
        fmax(0.0, bounds.size.width - arrowWidth - 10.0),
        fmax(0.0, bounds.size.height - 6.0));
    if (_image != nil) {
        NSSize imageSize = _image.size;
        if (imageSize.width > 0.0 && imageSize.height > 0.0) {
            CGFloat ratio = fmin(content.size.width / imageSize.width,
                                 content.size.height / imageSize.height);
            if (_imageScaling == NSImageScaleProportionallyDown)
                ratio = fmin(1.0, ratio);
            NSSize drawn = NSMakeSize(imageSize.width * ratio,
                                      imageSize.height * ratio);
            NSRect imageRect = NSMakeRect(content.origin.x,
                content.origin.y + (content.size.height - drawn.height) / 2.0,
                drawn.width, drawn.height);
            [_image drawInRect:imageRect fromRect:NSZeroRect
                    operation:NSCompositeSourceOver fraction:1.0];
            content.origin.x += drawn.width + 4.0;
            content.size.width = fmax(0.0, content.size.width - drawn.width - 4.0);
        }
    }
    if (self.title.length != 0) {
        NSCell *titleCell = [[NSCell alloc] initTextCell:self.title];
        titleCell.alignment = 0;
        [titleCell drawInteriorWithFrame:content inView:self];
    }
    CGFloat centerX = NSMaxX(bounds) - arrowWidth / 2.0;
    CGFloat centerY = NSMinY(bounds) + bounds.size.height / 2.0;
    CGContextBeginPath(context);
    CGContextMoveToPoint(context, centerX - 3.0, centerY + 1.5);
    CGContextAddLineToPoint(context, centerX + 3.0, centerY + 1.5);
    CGContextAddLineToPoint(context, centerX, centerY - 2.0);
    CGContextClosePath(context);
    [[NSColor controlTextColor] setFill];
    CGContextFillPath(context);
}
@end
