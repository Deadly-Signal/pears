// SPDX-License-Identifier: MIT
#import <AppKit/NSTableRowView.h>
#include <math.h>

@implementation NSTableRowView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _selectionAlpha = 1.0;
        _selectionHighlightStyle = 0;
    }
    return self;
}

- (unsigned long long)rowViewType { return _rowViewType; }
- (void)setRowViewType:(unsigned long long)value { _rowViewType = value; }
- (signed char)isSelected { return _rowFlags.selected; }
- (void)setSelected:(signed char)value
{
    unsigned int selected = value != 0;
    if (_rowFlags.selected == selected)
        return;
    _rowFlags.selected = selected;
    // Tahoe updates its selection material and row background after selection
    // changes; invalidate this view so the local drawing pipeline can respond.
    [self setNeedsDisplay:YES];
}
- (signed char)isEmphasized { return _rowFlags.emphasized; }
- (void)setEmphasized:(signed char)value
{
    unsigned int emphasized = value != 0;
    if (_rowFlags.emphasized == emphasized)
        return;
    _rowFlags.emphasized = emphasized;
    [self setNeedsDisplay:YES];
}
- (signed char)isHighlighted { return _rowFlags.highlighted; }
- (void)setHighlighted:(signed char)value
{
    unsigned int highlighted = value != 0;
    if (_rowFlags.highlighted == highlighted)
        return;
    _rowFlags.highlighted = highlighted;
    [self setNeedsDisplay:YES];
}
- (signed char)isGroupRowStyle { return _rowFlags.groupRowStyle != 0; }
- (void)setGroupRowStyle:(signed char)value
{
    unsigned int groupRowStyle = (unsigned char)value & 0x3;
    if (_rowFlags.groupRowStyle == groupRowStyle)
        return;
    _rowFlags.groupRowStyle = groupRowStyle;
    [self setNeedsDisplay:YES];
}
- (signed char)isPreviousRowSelected { return _rowFlags.previousRowSelected; }
- (void)setPreviousRowSelected:(signed char)value
{
    _rowFlags.previousRowSelected = value != 0;
}
- (signed char)isNextRowSelected { return _rowFlags.nextRowSelected; }
- (void)setNextRowSelected:(signed char)value
{
    _rowFlags.nextRowSelected = value != 0;
}
- (signed char)isFloating { return _rowFlags.isFloating; }
- (void)setFloating:(signed char)value { _rowFlags.isFloating = value != 0; }
- (signed char)isTargetForDropOperation
{
    return _rowFlags.targetForDropOperation;
}
- (void)setTargetForDropOperation:(signed char)value
{
    _rowFlags.targetForDropOperation = value != 0;
}
- (signed char)emphasizedForDropOperation
{
    return _rowFlags.emphasizedForDropOperation;
}
- (void)setEmphasizedForDropOperation:(signed char)value
{
    _rowFlags.emphasizedForDropOperation = value != 0;
}
- (signed char)isStatic { return _rowFlags.isStatic; }
- (void)setIsStatic:(signed char)value { _rowFlags.isStatic = value != 0; }
- (long long)selectionHighlightStyle { return _selectionHighlightStyle; }
- (void)setSelectionHighlightStyle:(long long)value
{
    _selectionHighlightStyle = value;
}
- (long long)draggingDestinationFeedbackStyle
{
    return _draggingDestinationFeedbackStyle;
}
- (void)setDraggingDestinationFeedbackStyle:(long long)value
{
    _draggingDestinationFeedbackStyle = value;
}
- (double)indentationForDropOperation { return _dropOperationIndentation; }
- (void)setIndentationForDropOperation:(double)value
{
    if (isfinite(value) && value >= 0.0)
        _dropOperationIndentation = value;
}
- (double)selectionAlpha { return _selectionAlpha; }
- (void)setSelectionAlpha:(double)value
{
    if (isfinite(value))
        _selectionAlpha = fmin(1.0, fmax(0.0, value));
}
- (unsigned long long)gridStyleMask { return _rowFlags.gridStyleMask; }
- (void)setGridStyleMask:(unsigned long long)value
{
    _rowFlags.gridStyleMask = (unsigned int)value & 0xf;
}
- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)value
{
    if (_backgroundColor == value)
        return;
    _savedBackgroundColor = _backgroundColor = [value copy];
    [self setNeedsDisplay:YES];
}
- (NSColor *)separatorColor { return _separatorColor; }
- (void)setSeparatorColor:(NSColor *)value { _separatorColor = value; }
- (long long)interiorBackgroundStyle
{
    // AppKit's light/dark content decision follows the row's explicit fill
    // when present; selection otherwise uses the dark-content convention.
    return _backgroundColor != nil && !_rowFlags.selected ? 0 :
           (_rowFlags.selected ? 1 : 0);
}
- (NSTintConfiguration *)_contentTintConfiguration
{
    return _contentTintConfiguration;
}
- (void)_setContentTintConfiguration:(NSTintConfiguration *)value
{
    _contentTintConfiguration = value;
}
- (long long)numberOfColumns { return _columnCount; }
- (double)_backgroundOffset { return _backgroundOffset; }
- (void)_setBackgroundOffset:(double)value
{
    if (isfinite(value))
        _backgroundOffset = value;
}
- (signed char)_usingCachedImageOnly { return _rowFlags.usingCachedImageOnly; }
- (void)_setUsingCachedImageOnly:(signed char)value
{
    _rowFlags.usingCachedImageOnly = value != 0;
}
- (signed char)_locationNeedsUpdating
{
    return _rowFlags.locationNeedsUpdating;
}
- (void)_setLocationNeedsUpdating:(signed char)value
{
    _rowFlags.locationNeedsUpdating = value != 0;
}
- (signed char)_keyViewLoopIsDirty { return _rowFlags.keyViewLoopIsDirty; }
- (void)_setKeyViewLoopIsDirty:(signed char)value
{
    _rowFlags.keyViewLoopIsDirty = value != 0;
}
- (signed char)canUseSelectionMaterialWithRegularHighlights
{
    return _rowFlags.canUseSelectionMaterialWithRegularHighlights;
}
- (void)setCanUseSelectionMaterialWithRegularHighlights:(signed char)value
{
    _rowFlags.canUseSelectionMaterialWithRegularHighlights = value != 0;
}
- (signed char)_showingActionButtons { return _rowFlags.showingActionButtons; }
- (void)_setShowingActionButtons:(signed char)value
{
    _rowFlags.showingActionButtons = value != 0;
}

- (void)layout
{
    // Row subviews are positioned by the table's layout engine.
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSRect bounds = self.bounds;
    NSRect rect = NSIntersectionRect(bounds, dirtyRect);
    if (NSIsEmptyRect(rect))
        return;

    NSColor *fillColor = _backgroundColor;
    if (_rowFlags.selected && _selectionHighlightStyle != 0)
        fillColor = [NSColor selectedControlColor];
    else if (_rowFlags.highlighted && fillColor == nil)
        fillColor = [NSColor selectedControlColor];

    if (fillColor != nil) {
        [fillColor setFill];
        NSRectFill(rect);
    }

    if (_separatorColor != nil && (_rowFlags.gridStyleMask & 0x8) != 0) {
        [_separatorColor setFill];
        NSRect separator = NSMakeRect(NSMinX(rect), NSMaxY(bounds) - 1.0,
                                      NSWidth(rect), 1.0);
        NSRect clippedSeparator = NSIntersectionRect(separator, rect);
        if (!NSIsEmptyRect(clippedSeparator))
            NSRectFill(clippedSeparator);
    }
}

- (void)prepareForReuse
{
    _rowFlags.targetForDropOperation = 0;
    _rowFlags.previousRowSelected = 0;
    _rowFlags.nextRowSelected = 0;
    _rowFlags.selected = 0;
    _rowFlags.emphasized = 0;
    _rowFlags.highlighted = 0;
    _rowFlags.emphasizedForDropOperation = 0;
    _dropOperationIndentation = 0.0;
    _selectionAlpha = 1.0;
    [self setNeedsDisplay:YES];
}

// TODO: Implement Tahoe selection materials, floating/group-row layers, and
// indentation-aware drop feedback.
@end
