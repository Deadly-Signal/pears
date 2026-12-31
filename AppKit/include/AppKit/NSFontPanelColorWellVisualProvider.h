// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSColorWell.h>
#import <AppKit/NSEdgeInsets.h>

// The shared visual-provider base is private in Tahoe; reserve its measured
// 0x70-byte instance payload here so this subclass retains the reference ABI.
@interface NSColorWellAppearanceBasedVisualProvider : NSObject {
@protected
    NSColor *_color;
    NSImage *_image;
    __weak NSColorWell *_controlView;
    id _endcapButton;
    NSRect _wellFrame;
    NSUInteger _controlSize;
    NSInteger _style;
    unsigned int _providerFlags;
    signed char _supportsAlpha;
    signed char _bordered;
    signed char _showsMixedState;
    signed char _hasPullDownBehavior;
    signed char _mouseInside;
    signed char _isOnEndcapButton;
    double _maxGain;
    __weak id _showColorPanelTarget;
    SEL _showColorPanelAction;
}
@property (copy) NSColor *color;
@property (retain) NSImage *image;
@property (weak) NSColorWell *controlView;
@property NSUInteger controlSize;
@property NSInteger style;
@property signed char supportsAlpha;
@property (getter=isEnabled) signed char enabled;
@property (getter=isActive) signed char active;
@property (getter=isBordered) signed char bordered;
@property signed char showsMixedState;
@property signed char hasPullDownBehavior;
@property (getter=isMouseInside) signed char mouseInside;
@property double maxGain;
@property (weak) id showColorPanelTarget;
@property SEL showColorPanelAction;
@property (getter=isOnEndcapButton) signed char isOnEndcapButton;
@property (readonly) NSEdgeInsets alignmentRectInsets;
@property (readonly) NSSize intrinsicContentSize;
@property (readonly) NSSize minimumDrawingSize;
- (void)drawRect:(NSRect)rect;
- (void)drawWellInside:(NSRect)rect;
- (signed char)drawColor;
@end

@interface NSFontPanelColorWellVisualProvider : NSColorWellAppearanceBasedVisualProvider {
@private
    long long colorWellType;
    NSColor *primaryColor, *secondaryColor;
    signed char _rendersButtonBezel, isToolbarWell;
    id colorRenderer;
    signed char _solariumMetrics;
    id _bezelRenderingButton;
    NSSize minIntrinsicSize;
    struct { void *first; void *second; } _symbolNameCharacterStorage, _symbolNameDocumentStorage;
}
@property long long colorWellType;
@property (retain) NSColor *primaryColor;
@property (retain) NSColor *secondaryColor;
@property BOOL rendersButtonBezel;
@property BOOL isToolbarWell;
@property (readonly) NSSize minimumDrawingSize;
@property (readonly) NSEdgeInsets alignmentRectInsets;
@property (readonly) NSSize intrinsicContentSize;
@property NSUInteger controlSize;
@property (weak) NSColorWell *controlView;
@property (retain) id colorRenderer;
@property BOOL solariumMetrics;
@property (retain) id bezelRenderingButton;
@property (readonly) NSSize minIntrinsicSize;
@property (readonly) BOOL colorSwatchIsRound;
@property (readonly) BOOL colorIsSelected;
@property (readonly) NSEdgeInsets colorSwatchEdgeInsets;
@property (readonly) NSColor *preferredSwatchColor;
@property (readonly) NSColor *swatchColor;
@property (readonly) NSColor *symbolColor;
@property (readonly) NSColor *contrastColor;
@property (readonly) NSString *symbolNameCharacter;
@property (readonly) NSString *symbolNameDocument;
@property (readonly) NSString *symbolName;
@property (readonly) NSImage *symbolImage;
@end
