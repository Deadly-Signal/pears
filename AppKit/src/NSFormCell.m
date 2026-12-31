// SPDX-License-Identifier: MIT
#import <AppKit/NSFormCell.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSAttributedString.h>
#import <math.h>

@implementation NSFormCell

// TODO: Route title/editor events and expose child accessibility geometry when
// the form-field view/accessibility backends are available.
- (instancetype)init { return [self initTextCell:@""]; }
- (instancetype)initTextCell:(NSString *)string
{
    self = [super initTextCell:@""];
    if (self != nil) {
        _titleCell = [[NSCell alloc] initTextCell:@""];
        _preferredTextFieldWidth = 100.0;
        [self setTitle:string ?: @""];
    }
    return self;
}
- (NSString *)title { return [_titleCell stringValue] ?: @""; }
- (void)setTitle:(NSString *)value { [_titleCell setStringValue:value ?: @""]; }
- (NSAttributedString *)attributedTitle { return [_titleCell attributedStringValue]; }
- (void)setAttributedTitle:(NSAttributedString *)value
{
    [_titleCell setAttributedStringValue:value];
}
- (double)titleWidth { return _titleWidth; }
- (void)setTitleWidth:(double)value
{
    _titleWidth = isfinite(value) ? fmax(0.0, value) : 0.0;
    _titleEndPoint = _titleWidth;
}
- (NSFont *)titleFont { return [_titleCell font]; }
- (void)setTitleFont:(NSFont *)font { [_titleCell setFont:font]; }
- (void)setTitleAlignment:(NSInteger)alignment
{
    if ([_titleCell respondsToSelector:@selector(setAlignment:)])
        [_titleCell setAlignment:alignment];
}
- (double)preferredTextFieldWidth { return _preferredTextFieldWidth; }
- (void)setPreferredTextFieldWidth:(double)value
{
    _preferredTextFieldWidth = isfinite(value) ? fmax(0.0, value) : 0.0;
}
- (NSSize)cellSizeForBounds:(NSRect)bounds
{
    NSSize size = [super cellSizeForBounds:bounds];
    size.width = fmax(size.width, _titleWidth + _preferredTextFieldWidth);
    return size;
}
- (NSRect)drawingRectForBounds:(NSRect)bounds
{
    NSRect result = [super drawingRectForBounds:bounds];
    result.origin.x += _titleWidth;
    result.size.width = fmax(0.0, result.size.width - _titleWidth);
    return result;
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    NSRect titleRect = frame;
    titleRect.size.width = fmin(frame.size.width, _titleWidth);
    [_titleCell drawWithFrame:titleRect inView:view];
    [super drawWithFrame:[self drawingRectForBounds:frame] inView:view];
}
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view
{
    [super drawInteriorWithFrame:[self drawingRectForBounds:frame] inView:view];
}

@end
