// SPDX-License-Identifier: MIT
#import <AppKit/NSFontPanelColorWellVisualProvider.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphics.h>

@implementation NSColorWellAppearanceBasedVisualProvider
@synthesize color = _color, image = _image, controlView = _controlView;
@synthesize controlSize = _controlSize, style = _style;
@synthesize supportsAlpha = _supportsAlpha, bordered = _bordered;
@synthesize showsMixedState = _showsMixedState, hasPullDownBehavior = _hasPullDownBehavior;
@synthesize mouseInside = _mouseInside, isOnEndcapButton = _isOnEndcapButton;
@synthesize maxGain = _maxGain, showColorPanelTarget = _showColorPanelTarget;
@synthesize showColorPanelAction = _showColorPanelAction;
- (signed char)isEnabled { return (_providerFlags >> 2) & 1; }
- (void)setEnabled:(signed char)value { _providerFlags = (_providerFlags & ~(1u << 2)) | ((value != 0) << 2); }
- (signed char)isActive { return (_providerFlags >> 3) & 1; }
- (void)setActive:(signed char)value { _providerFlags = (_providerFlags & ~(1u << 3)) | ((value != 0) << 3); }
- (NSEdgeInsets)alignmentRectInsets { return NSEdgeInsetsMake(0, 0, 0, 0); }
- (NSSize)intrinsicContentSize { return NSMakeSize(24, 24); }
- (NSSize)minimumDrawingSize { return NSMakeSize(20, 20); }
- (signed char)drawColor { return _color != nil; }
- (void)drawWellInside:(NSRect)rect {
    if (_image != nil) {
        [_image drawInRect:rect fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:1.0];
    } else if (_color != nil) {
        [_color set];
        NSRectFill(rect);
    }
}
- (void)drawRect:(NSRect)rect { [self drawWellInside:rect]; }
@end

@implementation NSFontPanelColorWellVisualProvider
@synthesize colorWellType, primaryColor, secondaryColor, rendersButtonBezel = _rendersButtonBezel, isToolbarWell, colorRenderer, solariumMetrics = _solariumMetrics, bezelRenderingButton = _bezelRenderingButton;
- (NSSize)minimumDrawingSize { return NSMakeSize(20.0, 20.0); }
- (NSEdgeInsets)alignmentRectInsets { return NSEdgeInsetsMake(0, 0, 0, 0); }
- (NSSize)intrinsicContentSize { return minIntrinsicSize; }
- (NSUInteger)controlSize { return 0; }
- (void)setControlSize:(NSUInteger)size { (void)size; }
- (NSColorWell *)controlView { return [super controlView]; }
- (void)setControlView:(NSColorWell *)view { [super setControlView:view]; }
- (NSSize)minIntrinsicSize { return minIntrinsicSize.width > 0 ? minIntrinsicSize : NSMakeSize(24, 24); }
- (BOOL)colorSwatchIsRound { return YES; }
- (BOOL)colorIsSelected { return primaryColor != nil; }
- (NSEdgeInsets)colorSwatchEdgeInsets { return NSEdgeInsetsMake(3, 3, 3, 3); }
- (NSColor *)preferredSwatchColor { return primaryColor ?: secondaryColor; }
- (NSColor *)swatchColor { return [self preferredSwatchColor]; }
- (NSColor *)symbolColor { return [NSColor controlBackgroundColor]; }
- (NSColor *)contrastColor { return [NSColor controlBackgroundColor]; }
- (NSString *)symbolNameCharacter { return @"textformat"; }
- (NSString *)symbolNameDocument { return @"doc"; }
- (NSString *)symbolName
{
    // Tahoe's getter selects the document symbol for type 2 and the character
    // symbol for type 1; unknown values fall back to the character symbol.
    return colorWellType == 2 ? [self symbolNameDocument] : [self symbolNameCharacter];
}
- (NSImage *)symbolImage
{
    return [NSImage imageWithSystemSymbolName:[self symbolName]];
}
- (void)drawWellInside:(NSRect)rect
{
    NSColor *swatch = [self preferredSwatchColor];
    if (swatch != nil) {
        [swatch set];
        NSRectFill(rect);
    }

    NSImage *symbol = [self symbolImage];
    if (symbol != nil) {
        NSSize size = NSMakeSize(MIN(NSWidth(rect), 12.0), MIN(NSHeight(rect), 12.0));
        NSRect symbolRect = NSMakeRect(NSMidX(rect) - size.width / 2.0,
                                       NSMidY(rect) - size.height / 2.0,
                                       size.width, size.height);
        [symbol drawInRect:symbolRect fromRect:NSZeroRect
                 operation:NSCompositeSourceOver fraction:1.0];
    }
}
@end
