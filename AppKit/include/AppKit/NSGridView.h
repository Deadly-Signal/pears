// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>

@class NSGridRow, NSGridColumn, NSGridCell;
@class NSMutableArray;
@class NSMapTable;
@class NSLayoutXAxisAnchor, NSLayoutYAxisAnchor;

// Tahoe x86-64: fields begin at 0x218 and the instance ends at 0x264.
@interface NSGridView : NSView {
@private
    long long _xPlacement;
    long long _yPlacement;
    long long _rowAlignment;
    double _rowSpacing;
    double _colSpacing;
    NSMutableArray *_columns;
    NSMutableArray *_rows;
    NSMapTable *_cellTable;
    long long _currentConstraintGeneration;
    struct { unsigned int isDecoding : 1; unsigned int _unused : 31; } _flags;
}
+ (instancetype)gridViewWithNumberOfColumns:(long long)columns rows:(long long)rows;
+ (instancetype)gridViewWithViews:(NSArray<NSArray<NSView *> *> *)views;
- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic, readonly) long long numberOfRows;
@property (nonatomic, readonly) long long numberOfColumns;
@property (nonatomic) long long xPlacement;
@property (nonatomic) long long yPlacement;
@property (nonatomic) long long rowAlignment;
@property (nonatomic) double rowSpacing;
@property (nonatomic) double columnSpacing;
- (NSGridRow *)rowAtIndex:(long long)index;
- (NSGridColumn *)columnAtIndex:(long long)index;
- (NSGridCell *)cellAtColumnIndex:(long long)column rowIndex:(long long)row;
- (NSGridCell *)cellForView:(NSView *)view;
- (NSGridRow *)addRowWithViews:(NSArray<NSView *> *)views;
- (NSGridColumn *)addColumnWithViews:(NSArray<NSView *> *)views;
- (NSGridRow *)insertRowAtIndex:(long long)index withViews:(NSArray<NSView *> *)views;
- (NSGridColumn *)insertColumnAtIndex:(long long)index withViews:(NSArray<NSView *> *)views;
- (void)removeRowAtIndex:(long long)index;
- (void)removeColumnAtIndex:(long long)index;
- (void)moveRowAtIndex:(long long)index toIndex:(long long)newIndex;
- (void)moveColumnAtIndex:(long long)index toIndex:(long long)newIndex;
- (void)deleteRow:(NSGridRow *)row;
- (void)deleteColumn:(NSGridColumn *)column;
- (long long)indexOfRow:(NSGridRow *)row;
- (long long)indexOfColumn:(NSGridColumn *)column;
- (void)mergeCellsInHorizontalRange:(NSRange)horizontalRange
                      verticalRange:(NSRange)verticalRange;
@end

@interface NSGridCell : NSObject {
@package
    __weak NSGridRow *_row;
    __weak NSGridColumn *_column;
    NSView *_contentView;
    __unsafe_unretained NSGridCell *_headOfMergedCell;
    NSArray *_customPlacementConstraints;
    long long _xPlacement;
    long long _yPlacement;
    long long _rowAlignment;
}
@property (nonatomic, readonly) NSView *contentView;
@property (nonatomic, readonly, weak) NSGridRow *row;
@property (nonatomic, readonly, weak) NSGridColumn *column;
@property (nonatomic) long long xPlacement;
@property (nonatomic) long long yPlacement;
@property (nonatomic) long long rowAlignment;
@property (nonatomic, copy) NSArray *customPlacementConstraints;
- (signed char)_isMerged;
@end

@interface NSGridRow : NSObject {
@package
    __weak NSGridView *_owningGridView;
    NSMutableArray *_cells;
    NSLayoutYAxisAnchor *_top;
    long long _yPlacement;
    long long _rowAlignment;
    long long _hasContentInGeneration;
    double _height;
    double _topPadding;
    double _bottomPadding;
    signed char _hidden;
}
@property (nonatomic, readonly, weak) NSGridView *gridView;
@property (nonatomic, readonly) long long numberOfCells;
@property (nonatomic) long long yPlacement;
@property (nonatomic) long long rowAlignment;
@property (nonatomic) double height;
@property (nonatomic) double topPadding;
@property (nonatomic) double bottomPadding;
@property (nonatomic, getter=isHidden) signed char hidden;
- (NSGridCell *)cellAtIndex:(long long)index;
@end

@interface NSGridColumn : NSObject {
@package
    __weak NSGridView *_owningGridView;
    NSLayoutXAxisAnchor *_leading;
    long long _hasContentInGeneration;
    long long _xPlacement;
    double _width;
    double _trailingPadding;
    double _leadingPadding;
    signed char _hidden;
    NSMutableArray *_cells;
}
@property (nonatomic, readonly, weak) NSGridView *gridView;
@property (nonatomic, readonly) long long numberOfCells;
@property (nonatomic) long long xPlacement;
@property (nonatomic) double width;
@property (nonatomic) double leadingPadding;
@property (nonatomic) double trailingPadding;
@property (nonatomic, getter=isHidden) signed char hidden;
- (NSGridCell *)cellAtIndex:(long long)index;
@end
