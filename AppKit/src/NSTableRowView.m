// SPDX-License-Identifier: MIT
#import <AppKit/NSTableRowView.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSObject.h>
#include <math.h>
#include <limits.h>
#include <stdlib.h>
#include <string.h>
#include <objc/runtime.h>
#include <objc/message.h>

static const void *NSTableRowViewColumnCapacityKey =
    &NSTableRowViewColumnCapacityKey;
static const void *NSTableRowViewMaterialColorKey =
    &NSTableRowViewMaterialColorKey;
static const void *NSTableRowViewAppearanceKey =
    &NSTableRowViewAppearanceKey;

static size_t NSTableRowViewColumnCapacity(NSTableRowView *row)
{
    NSNumber *capacity = objc_getAssociatedObject(
        row, NSTableRowViewColumnCapacityKey);
    return capacity != nil ? capacity.unsignedLongLongValue : 0;
}

static void NSTableRowViewSetColumnCapacity(NSTableRowView *row,
                                             size_t capacity)
{
    objc_setAssociatedObject(row, NSTableRowViewColumnCapacityKey,
                             @(capacity), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL NSTableRowViewEnsureColumnCapacity(NSTableRowView *row,
                                                id __unsafe_unretained **storage,
                                                size_t required)
{
    size_t capacity = NSTableRowViewColumnCapacity(row);
    if (required <= capacity)
        return YES;
    if (required > SIZE_MAX / sizeof(id))
        return NO;

    size_t newCapacity = capacity < 8 ? 8 : capacity;
    while (newCapacity < required) {
        if (newCapacity > SIZE_MAX / 2) {
            newCapacity = required;
            break;
        }
        newCapacity *= 2;
    }
    if (newCapacity > SIZE_MAX / sizeof(id))
        newCapacity = required;
    if (newCapacity > SIZE_MAX / sizeof(id))
        return NO;

    id __unsafe_unretained *views =
        (id __unsafe_unretained *)realloc(*storage,
                                          newCapacity * sizeof(id));
    if (views == NULL)
        return NO;
    memset(views + capacity, 0, (newCapacity - capacity) * sizeof(id));
    *storage = views;
    NSTableRowViewSetColumnCapacity(row, newCapacity);
    return YES;
}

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
    // Tahoe couples selection state to the row's selection alpha and redraws
    // its selection/background views when this bit changes.
    _selectionAlpha = selected || _rowFlags.targetForDropOperation ? 1.0 : 0.0;
    [self setNeedsDisplay:YES];
}
- (signed char)isEmphasized { return _rowFlags.emphasized; }
- (void)setEmphasized:(signed char)value
{
    unsigned int emphasized = value != 0;
    if (_rowFlags.emphasized == emphasized)
        return;
    _rowFlags.emphasized = emphasized;
    _rowFlags.backgroundStylesDirty = 1;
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
- (signed char)isGroupRowStyle { return _rowFlags.groupRowStyle; }
- (void)setGroupRowStyle:(signed char)value
{
    unsigned int groupRowStyle = (unsigned char)value & 0x3;
    if (_rowFlags.groupRowStyle == groupRowStyle)
        return;
    _rowFlags.groupRowStyle = groupRowStyle;
    _rowFlags.backgroundStylesDirty = 1;
    [self setNeedsDisplay:YES];
}
- (long long)groupRowStyle2 { return _rowFlags.groupRowStyle; }
- (void)setGroupRowStyle2:(long long)value
{
    unsigned int style = (unsigned long long)value & 0x3;
    if (_rowFlags.groupRowStyle == style)
        return;
    _rowFlags.groupRowStyle = style;
    _rowFlags.backgroundStylesDirty = 1;
    [self setNeedsDisplay:YES];
}
- (signed char)isPreviousRowSelected { return _rowFlags.previousRowSelected; }
- (void)setPreviousRowSelected:(signed char)value
{
    unsigned int selected = value != 0;
    if (_rowFlags.previousRowSelected == selected)
        return;
    _rowFlags.previousRowSelected = selected;
    [self setNeedsDisplay:YES];
}
- (signed char)isNextRowSelected { return _rowFlags.nextRowSelected; }
- (void)setNextRowSelected:(signed char)value
{
    unsigned int selected = value != 0;
    if (_rowFlags.nextRowSelected == selected)
        return;
    _rowFlags.nextRowSelected = selected;
    [self setNeedsDisplay:YES];
}
- (signed char)isFloating { return _rowFlags.isFloating; }
- (void)setFloating:(signed char)value
{
    unsigned int floating = value != 0;
    if (_rowFlags.isFloating == floating)
        return;
    _rowFlags.isFloating = floating;
    _rowFlags.backgroundStylesDirty = 1;
    [self setNeedsDisplay:YES];
}
- (signed char)isTargetForDropOperation
{
    return _rowFlags.targetForDropOperation;
}
- (void)setTargetForDropOperation:(signed char)value
{
    unsigned int target = value != 0;
    if (_rowFlags.targetForDropOperation == target)
        return;
    _rowFlags.targetForDropOperation = target;
    _selectionAlpha = target ? 1.0 : (_rowFlags.selected ? 1.0 : 0.0);
    [self setNeedsDisplay:YES];
}
- (signed char)emphasizedForDropOperation
{
    return _rowFlags.emphasizedForDropOperation;
}
- (void)setEmphasizedForDropOperation:(signed char)value
{
    unsigned int emphasized = value != 0;
    if (_rowFlags.emphasizedForDropOperation == emphasized)
        return;
    _rowFlags.emphasizedForDropOperation = emphasized;
    [self setNeedsDisplay:YES];
}
- (signed char)isStatic { return _rowFlags.isStatic; }
- (void)setIsStatic:(signed char)value { _rowFlags.isStatic = value != 0; }
- (long long)selectionHighlightStyle { return _selectionHighlightStyle; }
- (void)setSelectionHighlightStyle:(long long)value
{
    // Tahoe treats styles 2 and 3 as the same system selection material.
    if ((value & ~1LL) == 2)
        value = 2;
    if (_selectionHighlightStyle == value)
        return;
    _selectionHighlightStyle = value;
    _rowFlags.backgroundStylesDirty = 1;
    [self setNeedsDisplay:YES];
}
- (long long)draggingDestinationFeedbackStyle
{
    return _draggingDestinationFeedbackStyle;
}
- (void)setDraggingDestinationFeedbackStyle:(long long)value
{
    if (_draggingDestinationFeedbackStyle == value)
        return;
    _draggingDestinationFeedbackStyle = value;
    _rowFlags.backgroundStylesDirty = 1;
    [self setNeedsDisplay:YES];
    [self updateLayer];
}
- (double)indentationForDropOperation { return _dropOperationIndentation; }
- (void)setIndentationForDropOperation:(double)value
{
    if (isfinite(value) && value >= 0.0 &&
        _dropOperationIndentation != value) {
        _dropOperationIndentation = value;
        [self setNeedsDisplay:YES];
    }
}
- (double)selectionAlpha { return _selectionAlpha; }
- (void)setSelectionAlpha:(double)value
{
    if (isfinite(value)) {
        double alpha = fmin(1.0, fmax(0.0, value));
        if (_selectionAlpha != alpha) {
            _selectionAlpha = alpha;
            [self setNeedsDisplay:YES];
        }
    }
}
- (unsigned long long)gridStyleMask { return _rowFlags.gridStyleMask; }
- (void)setGridStyleMask:(unsigned long long)value
{
    unsigned int mask = (unsigned int)value & 0xf;
    if (_rowFlags.gridStyleMask == mask)
        return;
    _rowFlags.gridStyleMask = mask;
    [self setNeedsDisplay:YES];
}
- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)value
{
    if (_backgroundColor == value)
        return;
    _savedBackgroundColor = _backgroundColor = [value copy];
    _rowFlags.backgroundStylesDirty = 1;
    [self setNeedsDisplay:YES];
    [self updateLayer];
}
- (NSColor *)separatorColor { return _separatorColor; }
- (void)setSeparatorColor:(NSColor *)value
{
    if (_separatorColor == value)
        return;
    _separatorColor = value;
    [self setNeedsDisplay:YES];
}
- (long long)interiorBackgroundStyle
{
    return (_rowFlags.selected && _selectionHighlightStyle != 0) ||
           (_rowFlags.targetForDropOperation &&
            _draggingDestinationFeedbackStyle != 0) ? 1 : 0;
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
- (long long)columnCount { return _columnCount; }
- (long long)backgroundStyle { return [self interiorBackgroundStyle]; }
- (BOOL)drawsSeparator { return _rowFlags.gridStyleMask != 0; }
- (double)_backgroundOffset { return _backgroundOffset; }
- (void)_setBackgroundOffset:(double)value
{
    if (isfinite(value) && _backgroundOffset != value) {
        _backgroundOffset = value;
        [self setNeedsDisplay:YES];
    }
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
    unsigned int enabled = value != 0;
    if (_rowFlags.canUseSelectionMaterialWithRegularHighlights == enabled)
        return;
    _rowFlags.canUseSelectionMaterialWithRegularHighlights = enabled;
    [self setNeedsDisplay:YES];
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

- (void)setNumberOfColumns:(long long)count
{
    if (count < 0)
        return;
    if (count == _columnCount)
        return;
    if ((unsigned long long)count > SIZE_MAX / sizeof(id))
        return;
    if (count > _columnCount) {
        size_t oldCount = (size_t)_columnCount;
        size_t newCount = (size_t)count;
        if (!NSTableRowViewEnsureColumnCapacity(self, &_columnViews, newCount))
            return;
        memset(_columnViews + oldCount, 0,
               (newCount - oldCount) * sizeof(id));
    } else if (count < _columnCount) {
        for (long long index = count; index < _columnCount; index++)
            [_columnViews[index] removeFromSuperview];
        if (count == 0) {
            free(_columnViews);
            _columnViews = NULL;
            NSTableRowViewSetColumnCapacity(self, 0);
        }
    }
    _columnCount = count;
}

- (void)setView:(NSView *)view atColumn:(long long)column
{
    if (column < 0 || column >= _columnCount)
        return;
    NSView *oldView = _columnViews[column];
    if (oldView == view)
        return;
    if (oldView != nil)
        [oldView removeFromSuperview];
    _columnViews[column] = view;
    if (view != nil && view.superview != self)
        [self addSubview:view];
}

- (NSView *)viewAtColumn:(long long)column
{
    if (column < 0 || column >= _columnCount)
        return nil;
    return _columnViews[column];
}

- (void)insertColumnAtIndex:(long long)column
{
    if (column < 0 || column > _columnCount || _columnCount == LLONG_MAX)
        return;
    long long oldCount = _columnCount;
    [self setNumberOfColumns:oldCount + 1];
    if (_columnCount != oldCount + 1)
        return;
    for (long long index = oldCount; index > column; index--)
        _columnViews[index] = _columnViews[index - 1];
    _columnViews[column] = nil;
}

- (void)removeColumnAtIndex:(long long)column
{
    if (column < 0 || column >= _columnCount)
        return;
    [_columnViews[column] removeFromSuperview];
    for (long long index = column; index + 1 < _columnCount; index++)
        _columnViews[index] = _columnViews[index + 1];
    _columnViews[_columnCount - 1] = nil;
    [self setNumberOfColumns:_columnCount - 1];
}

- (void)moveViewsFromColumn:(long long)sourceColumn
                  toColumn:(long long)destinationColumn
{
    if (sourceColumn < 0 || sourceColumn >= _columnCount ||
        destinationColumn < 0 || destinationColumn >= _columnCount ||
        sourceColumn == destinationColumn)
        return;
    id __unsafe_unretained view = _columnViews[sourceColumn];
    if (sourceColumn < destinationColumn) {
        for (long long index = sourceColumn; index < destinationColumn; index++)
            _columnViews[index] = _columnViews[index + 1];
    } else {
        for (long long index = sourceColumn; index > destinationColumn; index--)
            _columnViews[index] = _columnViews[index - 1];
    }
    _columnViews[destinationColumn] = view;
}

- (void)removeViewAtUnknownColumn:(NSView *)view
{
    if (view == nil)
        return;
    for (long long column = 0; column < _columnCount; column++) {
        if (_columnViews[column] == view) {
            [self removeColumnAtIndex:column];
            return;
        }
    }
    [view removeFromSuperview];
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSRect bounds = self.bounds;
    NSRect rect = NSIntersectionRect(bounds, dirtyRect);
    if (NSIsEmptyRect(rect))
        return;

    [self drawBackgroundInRect:rect];
    [self drawSelectionInRect:rect];
    [self drawDraggingDestinationFeedbackInRect:rect];
    [self drawSeparatorInRect:rect];
}

- (void)drawBackgroundInRect:(NSRect)rect
{
    NSRect clippedRect = NSIntersectionRect(self.bounds, rect);
    if (NSIsEmptyRect(clippedRect))
        return;

    NSColor *fillColor = _backgroundColor;
    if (fillColor == nil && _rowFlags.isFloating)
        fillColor = [self _floatingMaterialColor];
    if (fillColor == nil && _rowFlags.groupRowStyle != 0)
        fillColor = [NSColor controlBackgroundColor];
    if (fillColor == nil && _rowFlags.highlighted)
        fillColor = [NSColor selectedControlColor];
    if (fillColor == nil)
        return;

    [fillColor setFill];
    NSRectFill(clippedRect);
}

- (signed char)wantsUpdateLayer
{
    return _selectionHighlightStyle == 2 || _rowFlags.isFloating ||
        _rowFlags.groupRowStyle != 0 || _backgroundColor != nil ||
        (_rowFlags.targetForDropOperation &&
         _draggingDestinationFeedbackStyle != 0);
}

- (void)updateLayer
{
    id layer = self.layer;
    if (layer == nil)
        return;
    NSColor *color = _backgroundColor;
    if (color == nil && _rowFlags.isFloating)
        color = [self _floatingMaterialColor];
    if (color == nil && _rowFlags.groupRowStyle != 0)
        color = [NSColor controlBackgroundColor];
    if (color == nil && _rowFlags.highlighted)
        color = [NSColor selectedControlColor];
    if (color == nil)
        color = [NSColor clearColor];
    if ([color respondsToSelector:sel_registerName("CGColor")]) {
        id cgColor = ((id (*)(id, SEL))[color methodForSelector:
            sel_registerName("CGColor")])(color, sel_registerName("CGColor"));
        SEL backgroundSelector = sel_registerName("setBackgroundColor:");
        if ([layer respondsToSelector:backgroundSelector])
            ((void (*)(id, SEL, id))[layer methodForSelector:
                backgroundSelector])(layer, backgroundSelector, cgColor);
    }
    objc_setAssociatedObject(self, NSTableRowViewMaterialColorKey, color,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _rowFlags.backgroundStylesDirty = 0;
}

- (NSColor *)_floatingMaterialColor
{
    SEL appearanceSelector = sel_registerName("effectiveAppearance");
    id appearance = [self respondsToSelector:appearanceSelector] ?
        ((id (*)(id, SEL))[self methodForSelector:appearanceSelector])
            (self, appearanceSelector) : nil;
    id previous = objc_getAssociatedObject(self, NSTableRowViewAppearanceKey);
    if (appearance != previous) {
        objc_setAssociatedObject(self, NSTableRowViewAppearanceKey, appearance,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, NSTableRowViewMaterialColorKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSColor *cached = objc_getAssociatedObject(self,
        NSTableRowViewMaterialColorKey);
    if (cached != nil)
        return cached;
    SEL lookupSelector = sel_registerName("colorNamed:");
    Class colorClass = NSClassFromString(@"NSColor");
    NSColor *color = nil;
    if ([colorClass respondsToSelector:lookupSelector]) {
        NSColor *(*lookup)(id, SEL, id) =
            (NSColor *(*)(id, SEL, id))(void *)objc_msgSend;
        color = lookup(colorClass, lookupSelector,
                       @"NSTableViewFloatingRowBackgroundColor");
    }
    color = color ?: [NSColor windowBackgroundColor];
    objc_setAssociatedObject(self, NSTableRowViewMaterialColorKey, color,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return color;
}

- (id)_preferredAppearance
{
    SEL selector = sel_registerName("effectiveAppearance");
    return [self respondsToSelector:selector] ?
        ((id (*)(id, SEL))[self methodForSelector:selector])(self, selector) :
        nil;
}

- (void)viewDidChangeEffectiveAppearance
{
    [super viewDidChangeEffectiveAppearance];
    objc_setAssociatedObject(self, NSTableRowViewAppearanceKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, NSTableRowViewMaterialColorKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _rowFlags.backgroundStylesDirty = 1;
    [self updateLayer];
    [self setNeedsDisplay:YES];
}

- (void)drawSelectionInRect:(NSRect)rect
{
    if (!_rowFlags.selected || _selectionHighlightStyle == 0 ||
        _selectionAlpha <= 0.0)
        return;

    NSRect clippedRect = NSIntersectionRect(self.bounds, rect);
    if (NSIsEmptyRect(clippedRect))
        return;

    NSColor *selectionColor = [NSColor selectedControlColor];
    if (!_rowFlags.emphasized) {
        NSColor *base = _backgroundColor != nil ? _backgroundColor
                                                : [NSColor windowBackgroundColor];
        selectionColor = [selectionColor blendedColorWithFraction:0.35
                                                         ofColor:base];
    }
    if (_selectionHighlightStyle == 2 && !_rowFlags.emphasized)
        selectionColor = [selectionColor colorWithAlphaComponent:0.72];
    if (_selectionAlpha < 1.0)
        selectionColor = [selectionColor colorWithAlphaComponent:_selectionAlpha];
    [selectionColor setFill];
    NSRectFill(clippedRect);
}

- (void)drawDraggingDestinationFeedbackInRect:(NSRect)rect
{
    if (!_rowFlags.targetForDropOperation ||
        _draggingDestinationFeedbackStyle == 0)
        return;

    NSRect feedbackRect = NSIntersectionRect(self.bounds, rect);
    if (NSIsEmptyRect(feedbackRect))
        return;

    if (_rowFlags.selected && _selectionHighlightStyle != 0 &&
        _selectionAlpha > 0.0)
        return;

    if (_dropOperationIndentation > 0.0) {
        double inset = fmin(_dropOperationIndentation, NSWidth(feedbackRect));
        feedbackRect.origin.x += inset;
        feedbackRect.size.width -= inset;
    }
    if (NSIsEmptyRect(feedbackRect))
        return;

    NSColor *dropColor = [NSColor selectedControlColor];
    if (_rowFlags.emphasizedForDropOperation)
        dropColor = [dropColor blendedColorWithFraction:0.25
                                                ofColor:[NSColor whiteColor]];
    [dropColor setFill];
    NSRectFill(feedbackRect);
}

- (void)drawSeparatorInRect:(NSRect)rect
{
    if (_separatorColor == nil || _rowFlags.gridStyleMask == 0)
        return;
    NSRect bounds = self.bounds;
    NSRect separator = NSZeroRect;
    if ((_rowFlags.gridStyleMask & 0x8) != 0)
        separator = NSMakeRect(NSMinX(bounds), NSMaxY(bounds) - 1.0,
                               NSWidth(bounds), 1.0);
    else if ((_rowFlags.gridStyleMask & 0x4) != 0)
        separator = NSMakeRect(NSMinX(bounds), NSMinY(bounds),
                               NSWidth(bounds), 1.0);
    else if ((_rowFlags.gridStyleMask & 0x3) != 0)
        separator = NSMakeRect(NSMinX(bounds), NSMaxY(bounds) - 1.0,
                               NSWidth(bounds), 1.0);
    NSRect clipped = NSIntersectionRect(separator, rect);
    if (!NSIsEmptyRect(clipped)) {
        [_separatorColor setFill];
        NSRectFill(clipped);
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
    _rowFlags.backgroundStylesDirty = 1;
    _rowFlags.isFloating = 0;
    objc_setAssociatedObject(self, NSTableRowViewMaterialColorKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, NSTableRowViewAppearanceKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _rowFlags.groupRowStyle = 0;
    _draggingDestinationFeedbackStyle = 0;
    _dropOperationIndentation = 0.0;
    _selectionAlpha = 1.0;
    [self setNeedsDisplay:YES];
}

@end
