// SPDX-License-Identifier: MIT
#import <AppKit/NSFontPanelColorWellVisualProvider.h>
#import <AppKit/NSColor.h>

// TODO: Reimplement the shared appearance-based color-well provider behavior.
@implementation NSColorWellAppearanceBasedVisualProvider
@end

@implementation NSFontPanelColorWellVisualProvider
@synthesize colorWellType, primaryColor, secondaryColor, rendersButtonBezel = _rendersButtonBezel, isToolbarWell, colorRenderer, solariumMetrics = _solariumMetrics, bezelRenderingButton = _bezelRenderingButton;
- (NSSize)minimumDrawingSize { return NSMakeSize(20.0, 20.0); }
- (NSEdgeInsets)alignmentRectInsets { return NSEdgeInsetsMake(0, 0, 0, 0); }
- (NSSize)intrinsicContentSize { return minIntrinsicSize; }
- (NSUInteger)controlSize { return 0; }
- (void)setControlSize:(NSUInteger)size { (void)size; }
- (NSColorWell *)controlView { return nil; }
- (void)setControlView:(NSColorWell *)view { (void)view; }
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
- (NSString *)symbolName { return [self symbolNameCharacter]; }
- (NSImage *)symbolImage
{
    // TODO: Resolve the font panel's character/document symbol through the system symbol catalog.
    return nil;
}
@end
