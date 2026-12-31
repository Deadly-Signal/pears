// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSColorWell.h>
#import <AppKit/NSEdgeInsets.h>

// The shared visual-provider base is private in Tahoe; reserve its measured
// 0x70-byte instance payload here so this subclass retains the reference ABI.
@interface NSColorWellAppearanceBasedVisualProvider : NSObject {
@private
    void *_providerStorage[14];
}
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
@property (retain) NSColorWell *controlView;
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
