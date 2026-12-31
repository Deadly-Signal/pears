// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <Foundation/NSArray.h>

@class NSCell;

typedef NS_ENUM(NSUInteger, NSMatrixMode) {
    NSRadioModeMatrix = 0,
    NSHighlightModeMatrix = 1,
    NSListModeMatrix = 2
};

@interface NSMatrix : NSControl {
@private
    id _reserved2;
    SEL _reserved3;
    SEL _doubleAction;
    SEL _errorAction;
    id _selectedCell;
    long long _selectedRow;
    long long _selectedCol;
    id _private;
    long long _numRows;
    NSSize _cellSize;
    NSSize _intercell;
    id _delegate;
    long long _numCols;
    id _font;
    id _cellClass;
    id _matrixBackgroundColor;
    id _cells;
    struct {
        unsigned int reservedMatrix:2;
        unsigned int cellSizeNeedsAutorecalc:1;
        unsigned int autorecalculatesCellSize:1;
        unsigned int drawingContextMenuHighlightOnAllSelectedRows:1;
        unsigned int drawingContextMenuHighlight:1;
        unsigned int browserOptimizationsEnabled:1;
        unsigned int reservedMatrix3:1;
        unsigned int tmpAllowNonVisibleCellsToBecomeFirstResponder:1;
        unsigned int reservedMatrix2:3;
        unsigned int checkForSimpleTrackingMode:1;
        unsigned int useSimpleTrackingMode:1;
        unsigned int refusesFirstResponder:1;
        unsigned int dontScroll:1;
        unsigned int changingSelectionWithKeyboard:1;
        unsigned int onlySetKeyCell:1;
        unsigned int currentlySelectingCell:1;
        unsigned int allowsIncrementalSearching:1;
        unsigned int tabKeyTraversesCellsExplicitlySet:1;
        unsigned int tabKeyTraversesCells:1;
        unsigned int drawingAncestor:1;
        unsigned int autosizeCells:1;
        unsigned int drawsBackground:1;
        unsigned int drawsCellBackground:1;
        unsigned int selectionByRect:1;
        unsigned int autoscroll:1;
        unsigned int allowEmptySel:1;
        unsigned int listMode:1;
        unsigned int radioMode:1;
        unsigned int highlightMode:1;
    } _mFlags;
    id _protoCell;
}

- (instancetype)initWithFrame:(NSRect)frame mode:(NSUInteger)mode cellClass:(Class)cellClass numberOfRows:(NSInteger)rows numberOfColumns:(NSInteger)columns;
@property NSMatrixMode mode;
@property (readonly) NSInteger numberOfRows;
@property (readonly) NSInteger numberOfColumns;
- (NSCell *)cellAtRow:(NSInteger)row column:(NSInteger)column;
@property (readonly) NSCell *selectedCell;
@property (readonly) NSInteger selectedRow;
@property (readonly) NSInteger selectedColumn;
@property SEL doubleAction;
@property BOOL allowsEmptySelection;
- (NSArray *)selectedCells;
- (void)selectCellAtRow:(NSInteger)row column:(NSInteger)column;
- (void)setSelectionFrom:(NSInteger)from to:(NSInteger)to anchor:(NSInteger)anchor highlight:(BOOL)highlight;
- (void)deselectSelectedCell;
- (void)deselectAllCells;
@property (getter=isSelectionByRect) BOOL selectionByRect;
@property Class cellClass;
@property (copy) NSCell *prototype;
- (void)renewRows:(NSInteger)rows columns:(NSInteger)columns;
@property NSSize cellSize;
@property NSSize intercellSpacing;
- (NSRect)cellFrameAtRow:(NSInteger)row column:(NSInteger)column;
- (BOOL)getRow:(NSInteger *)row column:(NSInteger *)column forPoint:(NSPoint)point;
- (void)addRow;
- (void)addColumn;
- (void)insertRow:(NSInteger)row;
- (void)insertColumn:(NSInteger)column;
- (void)removeRow:(NSInteger)row;
- (void)removeColumn:(NSInteger)column;
- (void)putCell:(NSCell *)cell atRow:(NSInteger)row column:(NSInteger)column;
- (void)moveUp:(id)sender;
- (void)moveDown:(id)sender;
- (void)moveLeft:(id)sender;
- (void)moveRight:(id)sender;
- (void)keyDown:(id)event;
- (void)mouseDown:(id)event;
@end
