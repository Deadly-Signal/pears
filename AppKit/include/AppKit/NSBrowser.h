// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSScroller;
@class NSBrowser;
@class NSBrowserCell;
@protocol NSBrowserDelegate <NSObject>
@optional
- (long long)browser:(NSBrowser *)browser numberOfRowsInColumn:(long long)column;
- (id)browser:(NSBrowser *)browser child:(long long)index ofItem:(id)item;
- (BOOL)browser:(NSBrowser *)browser isLeafItem:(id)item;
- (BOOL)browser:(NSBrowser *)browser shouldSelectRow:(long long)row inColumn:(long long)column;
- (BOOL)browser:(NSBrowser *)browser isColumnValid:(long long)column;
- (double)browser:(NSBrowser *)browser columnWidthForColumn:(long long)column;
- (void)browser:(NSBrowser *)browser selectRow:(long long)row inColumn:(long long)column;
- (void)browser:(NSBrowser *)browser willDisplayCell:(id)cell atRow:(long long)row column:(long long)column;
- (NSString *)browser:(NSBrowser *)browser titleOfColumn:(long long)column;
@end

@interface NSBrowser : NSControl {
@private
    __weak id _delegate;
    SEL _doubleAction;
    id _cellPrototype;
    NSSize _columnSize;
    short _numberOfVisibleColumns;
    short _minColumnWidth;
    short _firstVisibleColumn;
    short _maxVisibleColumns;
    NSMutableArray<NSString *> *_titles;
    NSString *_pathSeparator;
    id _brAuxiliaryStorage;
    NSString *_firstColumnTitle;
    NSScroller *_scroller;
    struct {
        unsigned int firstVisibleCalculationDisabled : 1;
        unsigned int prefersAllColumnUserResizing : 1;
        unsigned int usesSmallScrollers : 1;
        unsigned int usesSmallSizeTitleFont : 1;
        unsigned int actionNeedsToBeSent : 1;
        unsigned int acceptsFirstMouse : 1;
        unsigned int refusesFirstResponder : 1;
        unsigned int disableCompositing : 6;
        unsigned int delegateSelectsCellsByRow : 1;
        unsigned int allowsIncrementalSearching : 1;
        unsigned int time : 1;
        unsigned int hasHorizontalScroller : 1;
        unsigned int prohibitEmptySel : 1;
        unsigned int sendActionOnArrowKeys : 1;
        unsigned int dontDrawTitles : 1;
        unsigned int acceptArrowKeys : 1;
        unsigned int delegateValidatesColumns : 1;
        unsigned int delegateDoesNotCreateRowsInMatrix : 1;
        unsigned int delegateSelectsCellsByString : 1;
        unsigned int delegateSetsTitles : 1;
        unsigned int delegateImplementsWillDisplayCell : 1;
        unsigned int separateColumns : 1;
        unsigned int titleFromPrevious : 1;
        unsigned int isTitled : 1;
        unsigned int reuseColumns : 1;
        unsigned int allowsBranchSelection : 1;
        unsigned int allowsMultipleSelection : 1;
    } _brflags;
    Class _matrixClass;
    NSMutableArray *_columns;
    struct { double top, left, bottom, right; } _contentInsets;
    unsigned int _automaticallyAdjustsContentInsets : 1;
    id _titlebarOverhangObservation;
}

+ (Class)cellClass;
- (void)setCellClass:(Class)cellClass;

@property (nonatomic, readonly, getter=isLoaded) BOOL loaded;
@property (nonatomic) SEL doubleAction;
@property (nonatomic, retain) id cellPrototype;
@property (nonatomic, weak) id<NSBrowserDelegate> delegate;
@property (nonatomic) BOOL reusesColumns;
@property (nonatomic) BOOL hasHorizontalScroller;
@property (nonatomic) BOOL autohidesScroller;
@property (nonatomic) BOOL separatesColumns;
@property (nonatomic, getter=isTitled) BOOL titled;
@property (nonatomic) double minColumnWidth;
@property (nonatomic) long long maxVisibleColumns;
@property (nonatomic) BOOL allowsMultipleSelection;
@property (nonatomic) BOOL allowsBranchSelection;
@property (nonatomic) BOOL allowsEmptySelection;
@property (nonatomic) BOOL takesTitleFromPreviousColumn;
@property (nonatomic) BOOL sendsActionOnArrowKeys;
@property (nonatomic, copy) NSString *pathSeparator;
@property (nonatomic, readonly) long long clickedColumn;
@property (nonatomic, readonly) long long clickedRow;
@property (nonatomic, readonly) long long selectedColumn;
@property (nonatomic, readonly) id selectedCell;
@property (nonatomic, readonly, copy) NSArray *selectedCells;
@property (nonatomic, copy) id selectionIndexPath;
@property (nonatomic, copy) NSArray *selectionIndexPaths;
@property (nonatomic) long long lastColumn;
@property (nonatomic, readonly) long long numberOfVisibleColumns;
@property (nonatomic, readonly) long long firstVisibleColumn;
@property (nonatomic, readonly) long long lastVisibleColumn;
@property (nonatomic) long long previewColumn;
@property (nonatomic, readonly) double titleHeight;
@property (nonatomic) unsigned long long columnResizingType;
@property (nonatomic) BOOL prefersAllColumnUserResizing;
@property (nonatomic) double rowHeight;
@property (nonatomic, copy) NSString *columnsAutosaveName;
@property (nonatomic) BOOL allowsTypeSelect;
@property (nonatomic, retain) NSColor *backgroundColor;

- (NSString *)path;
- (NSString *)pathToColumn:(long long)column;
- (BOOL)setPath:(NSString *)path;
- (void)addColumn;
- (void)addColumnForItem:(id)item;
- (NSString *)titleOfColumn:(long long)column;
- (void)setTitle:(NSString *)title ofColumn:(long long)column;
- (double)columnWidthForColumnContentWidth:(double)width;
- (double)columnWidthForColumn:(long long)column;
- (void)validateVisibleColumns;
- (id)matrixInColumn:(long long)column;
- (long long)numberOfRowsInColumn:(long long)column;
- (id)itemAtRow:(long long)row inColumn:(long long)column;
- (BOOL)isLeafItem:(id)item;
- (id)preparedCellAtRow:(long long)row inColumn:(long long)column;
- (void)selectRow:(long long)row inColumn:(long long)column;
- (void)selectRowIndexes:(NSIndexSet *)indexes inColumn:(long long)column;
- (NSIndexSet *)selectionIndexesInColumn:(long long)column;
- (long long)selectedRowInColumn:(long long)column;
- (id)selectedCellInColumn:(long long)column;
- (void)reloadColumn:(long long)column;
- (void)setWidth:(double)width ofColumn:(long long)column;
- (double)widthOfColumn:(long long)column;
- (void)scrollColumnsLeftBy:(long long)columns;
- (void)scrollColumnsRightBy:(long long)columns;
- (void)mouseDown:(id)event;
- (void)keyDown:(id)event;
- (void)doClick:(id)sender;
- (void)doDoubleClick:(id)sender;
@end
