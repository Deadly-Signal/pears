// SPDX-License-Identifier: MIT
#pragma once

// Tahoe gives this subclass its own _backgroundColor ivar; keep the superclass
// spelling private while preserving the measured subclass layout.
#define PEARS_NSView_BACKGROUND_COLOR_SHADOWED 1
#import <AppKit/NSView.h>
#undef PEARS_NSView_BACKGROUND_COLOR_SHADOWED
#import <AppKit/NSColor.h>
#import <Foundation/NSDictionary.h>

@class NSTableView;
@class NSTintConfiguration;
@class CALayer;

// Tahoe 26 x86-64 row storage. Rendering-only state remains opaque or defaulted.
@interface NSTableRowView : NSView {
@private
    NSTableView *_tableView;
    id __unsafe_unretained *_columnViews;
    long long _columnCount;
    id _styleData;
    long long _selectionHighlightStyle;
    long long _draggingDestinationFeedbackStyle;
    double _dropOperationIndentation;
    NSColor *_backgroundColor;
    NSColor *_savedBackgroundColor;
    NSColor *_separatorColor;
    CALayer *_backgroundLayer;
    NSView *_selectedBackgroundView;
    NSMutableDictionary *_columnConstraints;
    unsigned long long _maskedCornersMask;
    NSTintConfiguration *_contentTintConfiguration;
    double _backgroundOffset;
    double _selectionAlpha;
    id _separatorDrawingViewForOverride;
    NSMutableArray *_associatedViews;
    struct {
        unsigned int targetForDropOperation : 1;
        unsigned int groupRowStyle : 2;
        unsigned int previousRowSelected : 1;
        unsigned int nextRowSelected : 1;
        unsigned int selected : 1;
        unsigned int emphasized : 1;
        unsigned int highlighted : 1;
        unsigned int backgroundStylesDirty : 1;
        unsigned int isFloating : 1;
        unsigned int usingCachedImageOnly : 1;
        unsigned int gridStyleMask : 4;
        unsigned int updatingBackgroundStyle : 1;
        unsigned int locationNeedsUpdating : 1;
        unsigned int isStatic : 1;
        unsigned int selectionBlendingMode : 1;
        unsigned int forDeletion : 1;
        unsigned int emphasizedForDropOperation : 1;
        unsigned int keyViewLoopIsDirty : 1;
        unsigned int hasLayoutChangeListener : 1;
        unsigned int canUseSelectionMaterialWithRegularHighlights : 1;
        unsigned int needsDelayedStyleDataUpdate : 1;
        unsigned int showingActionButtons : 1;
        unsigned int subclassOverridesDrawBackground : 1;
        unsigned int subclassOverridesDraggingFeedback : 1;
        unsigned int subclassOverridesDrawRect : 1;
        unsigned int subclassOverridesDrawSelection : 1;
        unsigned int subclassOverridesDrawSeparator : 1;
        unsigned int updatingSeparatorDrawingView : 1;
    } _rowFlags;
    unsigned int _rowSwipeCachedClipsToBounds : 1;
    unsigned int _cachedHasSolariumAppearance;
    unsigned long long _rowViewType;
}

- (instancetype)initWithFrame:(NSRect)frame;
- (void)layout;
- (long long)columnCount;
- (long long)backgroundStyle;
- (BOOL)drawsSeparator;
- (void)prepareForReuse;
- (long long)groupRowStyle2;
- (void)setGroupRowStyle2:(long long)style;
- (void)setView:(NSView *)view atColumn:(long long)column;
- (NSView *)viewAtColumn:(long long)column;
- (void)insertColumnAtIndex:(long long)column;
- (void)removeColumnAtIndex:(long long)column;
- (void)moveViewsFromColumn:(long long)sourceColumn
                  toColumn:(long long)destinationColumn;
- (void)removeViewAtUnknownColumn:(NSView *)view;
- (void)setNumberOfColumns:(long long)count;
- (void)drawBackgroundInRect:(NSRect)rect;
- (void)drawSelectionInRect:(NSRect)rect;
- (void)drawDraggingDestinationFeedbackInRect:(NSRect)rect;
- (signed char)wantsUpdateLayer;
- (void)updateLayer;
- (void)viewDidChangeEffectiveAppearance;
@property (nonatomic) unsigned long long rowViewType;
@property (nonatomic, getter=isSelected) signed char selected;
@property (nonatomic, getter=isEmphasized) signed char emphasized;
@property (nonatomic, getter=isHighlighted) signed char highlighted;
@property (nonatomic, getter=isGroupRowStyle) signed char groupRowStyle;
@property (nonatomic, readonly) long long interiorBackgroundStyle;
@property (nonatomic, getter=isPreviousRowSelected) signed char previousRowSelected;
@property (nonatomic, getter=isNextRowSelected) signed char nextRowSelected;
@property (nonatomic, getter=isFloating) signed char floating;
@property (nonatomic, getter=isTargetForDropOperation)
    signed char targetForDropOperation;
@property (nonatomic) signed char emphasizedForDropOperation;
@property (nonatomic) signed char isStatic;
@property (nonatomic) long long selectionHighlightStyle;
@property (nonatomic) long long draggingDestinationFeedbackStyle;
@property (nonatomic) double indentationForDropOperation;
@property (nonatomic) double selectionAlpha;
@property (nonatomic) unsigned long long gridStyleMask;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic, retain) NSColor *separatorColor;
@property (nonatomic, copy, getter=_contentTintConfiguration,
    setter=_setContentTintConfiguration:)
    NSTintConfiguration *contentTintConfiguration;
@property (nonatomic, readonly) long long numberOfColumns;
@property (nonatomic, getter=_backgroundOffset, setter=_setBackgroundOffset:)
    double backgroundOffset;
@property (nonatomic, getter=_usingCachedImageOnly,
    setter=_setUsingCachedImageOnly:)
    signed char usingCachedImageOnly;
@property (nonatomic, getter=_locationNeedsUpdating,
    setter=_setLocationNeedsUpdating:)
    signed char locationNeedsUpdating;
@property (nonatomic, getter=_keyViewLoopIsDirty,
    setter=_setKeyViewLoopIsDirty:)
    signed char keyViewLoopIsDirty;
@property (nonatomic) signed char canUseSelectionMaterialWithRegularHighlights;
@property (nonatomic, getter=_showingActionButtons,
    setter=_setShowingActionButtons:)
    signed char showingActionButtons;
@end
