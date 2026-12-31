// SPDX-License-Identifier: MIT
#import <AppKit/NSTableCellView.h>
#import <Foundation/NSArray.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSObject.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>

static const double PearsTableCellImageGap = 6.0;

@implementation NSTableCellView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil)
        _rowSizeStyle = 0;
    return self;
}

- (id)objectValue { return _objectValue; }
- (void)setObjectValue:(id)value
{
    if (_objectValue == value || [_objectValue isEqual:value])
        return;
    _objectValue = value;
    if (_textField != nil)
        [_textField setObjectValue:value];
    [self setNeedsDisplay:YES];
}
- (NSTextField *)textField { return _textField; }
- (void)setTextField:(NSTextField *)field
{
    if (_textField == field)
        return;
    [_textField removeFromSuperview];
    _textField = field;
    if (field != nil) {
        [self addSubview:field];
        // Keep the displayed value authoritative even when the cell value is nil.
        [field setObjectValue:_objectValue];
        [field setNeedsDisplay:YES];
        [self _setBackgroundStyleForSubtree:_backgroundStyle];
        [self _updateViewsForTintConfiguration];
    }
    [self layout];
}
- (NSImageView *)imageView { return _imageView; }
- (void)setImageView:(NSImageView *)view
{
    if (_imageView == view)
        return;
    [_imageView removeFromSuperview];
    _imageView = view;
    if (view != nil) {
        [self addSubview:view];
        [view setNeedsDisplay:YES];
        [self _setBackgroundStyleForSubtree:_backgroundStyle];
        [self _updateViewsForTintConfiguration];
    }
    [self layout];
}
- (long long)backgroundStyle { return _backgroundStyle; }
- (void)setBackgroundStyle:(long long)value
{
    BOOL changed = _backgroundStyle != value;
    _backgroundStyle = value;
    [super setNeedsDisplay:YES];
    if (changed) {
        [self _setBackgroundStyleForSubtree:value];
        [self updateLayer];
    }
}

- (void)_setBackgroundStyleForSubtree:(long long)value
{
    // Tahoe dispatches through a styling-field accessor before refreshing the
    // cell's image. Keep this local equivalent safe for missing/replaced outlets.
    NSTextField *stylingField = [self _textFieldForStyling];
    if (stylingField != nil)
        [stylingField setNeedsDisplay:YES];
    if (_imageView != nil)
        [_imageView setNeedsDisplay:YES];
    (void)value;
}
- (NSTextField *)_textFieldForStyling
{
    return _textField;
}

- (void)_updateViewsForTintConfiguration
{
    SEL tintSelector = sel_registerName("setTintConfiguration:");
    NSTextField *stylingField = [self _textFieldForStyling];
    id configuration = _tintConfiguration;
    if ([stylingField respondsToSelector:tintSelector]) {
        void (*sendTint)(id, SEL, id) = (void (*)(id, SEL, id))(void *)objc_msgSend;
        sendTint(stylingField, tintSelector, configuration);
    }
    if ([_imageView respondsToSelector:tintSelector]) {
        void (*sendTint)(id, SEL, id) = (void (*)(id, SEL, id))(void *)objc_msgSend;
        sendTint(_imageView, tintSelector, configuration);
    }
    [stylingField setNeedsDisplay:YES];
    [_imageView setNeedsDisplay:YES];
}
- (signed char)wantsUpdateLayer { return YES; }
- (void)updateLayer
{
    id layer = self.layer;
    if (layer == nil)
        return;
    NSColor *color = self.backgroundStyle != 0 ?
        [NSColor selectedControlColor] : [NSColor clearColor];
    if ([color respondsToSelector:sel_registerName("CGColor")]) {
        id cgColor = ((id (*)(id, SEL))[color methodForSelector:
            sel_registerName("CGColor")])(color, sel_registerName("CGColor"));
        SEL backgroundSelector = sel_registerName("setBackgroundColor:");
        if ([layer respondsToSelector:backgroundSelector])
            ((void (*)(id, SEL, id))[layer methodForSelector:
                backgroundSelector])(layer, backgroundSelector, cgColor);
    }
}
- (long long)rowSizeStyle { return _rowSizeStyle; }
- (void)setRowSizeStyle:(long long)value { _rowSizeStyle = value; }
- (NSTintConfiguration *)tintConfiguration { return _tintConfiguration; }
- (void)setTintConfiguration:(NSTintConfiguration *)value
{
    if (_tintConfiguration == value)
        return;
    _tintConfiguration = value;
    [self _updateViewsForTintConfiguration];
    [self setNeedsDisplay:YES];
}
- (void)viewDidChangeEffectiveAppearance
{
    [super viewDidChangeEffectiveAppearance];
    [self _updateViewsForTintConfiguration];
    [self _setBackgroundStyleForSubtree:_backgroundStyle];
    [self setNeedsDisplay:YES];
}
- (NSArray *)draggingImageComponents { return @[]; }

- (NSRect)_imageViewFrame
{
    NSRect bounds = self.bounds;
    if (_imageView == nil)
        return NSZeroRect;
    double imageWidth = _imageView.frame.size.width;
    if (!isfinite(imageWidth) || imageWidth <= 0.0)
        imageWidth = fmin(bounds.size.height, 32.0);
    imageWidth = fmin(imageWidth, bounds.size.width);
    double imageHeight = fmin(bounds.size.height, imageWidth);
    return NSMakeRect(0.0, (bounds.size.height - imageHeight) / 2.0,
                      imageWidth, imageHeight);
}

- (NSRect)_textFieldFrame
{
    NSRect bounds = self.bounds;
    double leading = _imageView == nil ? 0.0 :
        NSMaxX([self _imageViewFrame]) + PearsTableCellImageGap;
    return NSMakeRect(leading, 0.0,
                      fmax(0.0, bounds.size.width - leading),
                      bounds.size.height);
}

- (void)layout
{
    if (_cellFlags.doingLayout)
        return;
    _cellFlags.doingLayout = 1;
    if (_imageView != nil)
        [_imageView setFrame:[self _imageViewFrame]];
    if (_textField != nil)
        [_textField setFrame:[self _textFieldFrame]];
    _cellFlags.doingLayout = 0;
}

- (void)setFrameSize:(NSSize)newSize
{
    NSSize oldSize = self.frame.size;
    [super setFrameSize:newSize];
    if (!NSEqualSizes(oldSize, newSize))
        [self layout];
}

- (void)_setIsGroupRow:(signed char)isGroupRow
           isSourceList:(signed char)isSourceList
         followsKeyState:(signed char)followsKeyState
{
    _cellFlags.isGroupRow = isGroupRow != 0;
    _cellFlags.isSourceList = isSourceList != 0;
    _cellFlags.followsKeyState = followsKeyState != 0;
}

@end
