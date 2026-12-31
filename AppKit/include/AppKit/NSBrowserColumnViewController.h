// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>
#import <Foundation/NSIndexSet.h>

@class NSBrowser;
@class NSMenu;

@interface NSBrowserColumnViewController : NSViewController {
@private
    NSBrowser *_browser;
    NSView *_columnView;
    NSViewController *_headerViewController;
    long long _columnIndex;
}
@property (retain, nonatomic) NSViewController *headerViewController;
@property (retain, nonatomic) NSView *columnView;
@property (retain) NSMenu *menu;
@property (nonatomic) long long columnIndex;
@property (nonatomic) signed char allowsMultipleSelection;
@property (nonatomic) signed char allowsEmptySelection;
@property (nonatomic) signed char drawsBackground;
@property (nonatomic) signed char allowsTypeSelect;
@property (readonly, nonatomic) unsigned long long numberOfRows;
@property (readonly, nonatomic) long long firstValidRowIndex;
@property (retain, nonatomic) NSIndexSet *selectionIndexes;
@property (nonatomic) NSBrowser *browser;
@property (readonly, nonatomic) long long selectedRow;
@property (readonly) NSArray *selectedItems;
- (void)sizeToFitWidth:(double)width;
- (id)childItemAtIndex:(long long)index;
- (long long)numberOfChildItems;
- (id)preparedCellAtRow:(long long)row;
- (id)objectValueForItem:(id)item;
- (signed char)isLeafItem:(id)item;
- (signed char)isLeafRow:(long long)row;
- (signed char)isExpandableRow:(long long)row;
- (void)reloadData;
- (void)reloadDataForRowIndexes:(NSIndexSet *)indexes;
- (long long)rowAtPoint:(NSPoint)point;
- (NSRect)frameOfRow:(long long)row;
- (void)setNeedsDisplayInRow:(long long)row;
- (void)noteHeightOfRowsWithIndexesChanged:(NSIndexSet *)indexes;
- (void)setRowHeight:(double)height;
- (double)rowHeight;
- (long long)nextValidRowIndexAfterIndex:(long long)index;
- (void)scrollRowToCenter:(long long)row;
- (id)currentTypeSelectSearchString;
- (id)titleOfSelectedRow;
- (signed char)shouldAddColumnForSelection;
- (double)widthThatFits;
- (void)willBeginResizingColumn:(long long)column;
- (void)didEndResizingColumn:(long long)column;
- (void)didChangeColumnSize;
- (id)dragImageForRowsWithIndexes:(NSIndexSet *)indexes withEvent:(id)event offset:(NSPoint *)offset;
- (void)editRow:(long long)row withEvent:(id)event select:(signed char)select;
- (void)setColumnView:(NSView *)view forcingFlippedBehavior:(signed char)behavior;
@end
