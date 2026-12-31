// SPDX-License-Identifier: MIT
#import <AppKit/NSSwitch.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsSwitchTitleKey;
static char PearsSwitchTrackColorKey;
static char PearsSwitchControlSizeKey;
static char PearsSwitchBezelStyleKey;

@implementation NSSwitch
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _presentationStateOverride = -1;
        self.state = 0;
        self.enabled = YES;
    }
    return self;
}
- (NSInteger)state { return self.integerValue; }
- (void)setState:(NSInteger)state
{
    NSInteger value = state < 0 ? 0 : (state > 1 ? 1 : state);
    [self setIntegerValue:value];
    [self setNeedsDisplay:YES];
}
- (NSString *)title { return objc_getAssociatedObject(self, &PearsSwitchTitleKey) ?: @""; }
- (void)setTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsSwitchTitleKey, [title copy] ?: @"",
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (NSColor *)trackColor
{
    return objc_getAssociatedObject(self, &PearsSwitchTrackColorKey);
}
- (void)setTrackColor:(NSColor *)color
{
    objc_setAssociatedObject(self, &PearsSwitchTrackColorKey, [color copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (NSUInteger)controlSize
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsSwitchControlSizeKey);
    return value == nil ? 0 : value.unsignedIntegerValue;
}
- (void)setControlSize:(NSUInteger)size
{
    objc_setAssociatedObject(self, &PearsSwitchControlSizeKey, @(size),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (NSUInteger)bezelStyle
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsSwitchBezelStyleKey);
    return value == nil ? 0 : value.unsignedIntegerValue;
}
- (void)setBezelStyle:(NSUInteger)style
{
    objc_setAssociatedObject(self, &PearsSwitchBezelStyleKey, @(style),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (void)_toggle
{
    if (!self.isEnabled)
        return;
    self.state = self.state == 1 ? 0 : 1;
    [self sendAction:self.action to:self.target];
}
- (void)performClick:(id)sender
{
    (void)sender;
    [self _toggle];
}
- (void)keyDown:(id)event
{
    (void)event;
    [self _toggle];
}
- (BOOL)accessibilityPerformPress
{
    [self _toggle];
    return YES;
}
- (id)accessibilityValue { return @(self.state == 1); }
- (id)accessibilityRoleAttribute { return @"AXSwitch"; }
- (id)accessibilityRole { return @"AXSwitch"; }
- (BOOL)isAccessibilityElement { return YES; }
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL)
        return;
    CGFloat height = MIN(self.bounds.size.height - 4.0, 20.0);
    CGFloat width = height * 1.8;
    NSRect track = NSMakeRect(NSMinX(self.bounds) + 2.0,
                              NSMidY(self.bounds) - height / 2.0, width, height);
    NSColor *trackColor = self.trackColor ?: (self.isEnabled ?
        (self.state == 1 ? [NSColor colorWithCalibratedRed:0.20 green:0.72
            blue:0.36 alpha:1.0] : [NSColor colorWithCalibratedWhite:0.65 alpha:1.0]) :
        [NSColor colorWithCalibratedWhite:0.8 alpha:1.0]);
    [trackColor setFill];
    CGContextAddEllipseInRect(context, track);
    CGContextFillPath(context);
    CGFloat knob = MAX(2.0, height - 4.0);
    CGFloat x = self.state == 1 ? NSMaxX(track) - knob - 2.0 :
        NSMinX(track) + 2.0;
    [[NSColor whiteColor] setFill];
    CGContextFillEllipseInRect(context,
        CGRectMake(x, NSMinY(track) + 2.0, knob, knob));
}
@end
