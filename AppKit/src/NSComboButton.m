// SPDX-License-Identifier: MIT
#import <AppKit/NSComboButton.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSButton.h>
#import <objc/runtime.h>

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
    // TODO: Match Tahoe's segmented text/image metrics and pull-down arrow artwork.
    if (_image != nil)
        [_image drawInRect:NSMakeRect(NSMinX(bounds) + 5.0, NSMinY(bounds) + 4.0,
                                      16.0, 16.0)
                  fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1.0];
    (void)[self title];
}
@end
