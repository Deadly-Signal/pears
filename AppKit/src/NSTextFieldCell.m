// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFieldCell.h>

@implementation NSTextFieldCell
- (instancetype)initTextCell:(NSString *)string
{
    self = [super initTextCell:string];
    if (self != nil) {
        _tfFlags.drawsBackground = 1;
        _tfFlags.bezelStyle = 1;
    }
    return self;
}
- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)value
{
    if (_backgroundColor != value) _backgroundColor = [value copy];
}
- (BOOL)drawsBackground { return _tfFlags.drawsBackground; }
- (void)setDrawsBackground:(BOOL)value { _tfFlags.drawsBackground = value != NO; }
- (NSColor *)textColor { return _textColor; }
- (void)setTextColor:(NSColor *)value
{
    if (_textColor != value) _textColor = [value copy];
}
- (unsigned long long)bezelStyle { return _tfFlags.bezelStyle; }
- (void)setBezelStyle:(unsigned long long)value
{
    _tfFlags.bezelStyle = (unsigned int)value & 7;
}
- (struct CGRect)drawingRectForBounds:(struct CGRect)bounds
{
    // Baseline behavior: subclasses such as NSTableHeaderCell adjust this
    // rect for sort indicators and other decorations.
    return bounds;
}

// TODO: Implement placeholder, attributed-text, visual-provider, editing,
// typesetting, accessibility, and bezel/background drawing behavior.
@end
