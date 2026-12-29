// SPDX-License-Identifier: MIT
#import <AppKit/NSColorWell.h>
#import <AppKit/NSColor.h>

@implementation NSColorWell

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _color = [[NSColor whiteColor] copy];
        _cwFlags.isBordered = 1;
        _maxGain = 1.0;
    }
    return self;
}

+ (instancetype)colorWellWithStyle:(long long)style
{
    NSColorWell *well = [[self alloc] initWithFrame:NSZeroRect];
    well.colorWellStyle = style;
    return well;
}

- (NSColor *)color { return _color; }

- (void)setColor:(NSColor *)color
{
    if (_color == color)
        return;
    _color = [color copy];
    [self setNeedsDisplay:YES];
}

- (id)objectValue { return self.color; }
- (void)setObjectValue:(id)value { self.color = value; }

- (BOOL)isActive { return _cwFlags.isActive != 0; }

- (void)activate:(BOOL)activate
{
    if (!self.isEnabled)
        activate = NO;
    _cwFlags.isActive = activate ? 1 : 0;
    [self setNeedsDisplay:YES];
}

- (void)deactivate { [self activate:NO]; }

- (void)setEnabled:(BOOL)enabled
{
    [super setEnabled:enabled];
    if (!enabled)
        [self deactivate];
}

- (BOOL)isBordered { return _cwFlags.isBordered != 0; }
- (void)setBordered:(BOOL)bordered
{
    _cwFlags.isBordered = bordered ? 1 : 0;
    [self setNeedsDisplay:YES];
}

- (long long)colorWellStyle { return _colorWellStyle; }
- (void)setColorWellStyle:(long long)style
{
    _colorWellStyle = style;
    [self setNeedsDisplay:YES];
}

- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)image
{
    _image = image;
    [self setNeedsDisplay:YES];
}

- (BOOL)isContinuous { return !_cwFlags.isNotContinuous; }
- (void)setContinuous:(BOOL)continuous
{
    _cwFlags.isNotContinuous = continuous ? 0 : 1;
}

- (void)performClick:(id)sender
{
    (void)sender;
    if (!self.isEnabled)
        return;
    [self activate:YES];
    (void)[self sendAction:self.action to:self.target];
}

- (void)drawRect:(NSRect)rect
{
    (void)rect;
    if (_color != nil)
        [_color setFill];
    NSRectFill(self.bounds);
}

@end
