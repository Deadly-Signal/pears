// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSGeometry.h>

@class NSColor;
@class NSTableColumn;
@class NSCell;
@class NSView;
@class NSTableRowView;
@class NSTableHeaderView;
@class NSTableViewRowAction;

@protocol NSTableViewDataSource
- (NSInteger)numberOfRowsInTableView:(id)tableView;
@optional
- (BOOL)tableView:(id)tableView writeRowsWithIndexes:(NSIndexSet *)rows
    toPasteboard:(id)pasteboard;
- (BOOL)tableView:(id)tableView validateDrop:(id)info
     proposedRow:(NSInteger)row
    proposedDropOperation:(unsigned long long *)operation;
- (BOOL)tableView:(id)tableView acceptDrop:(id)info
              row:(NSInteger)row dropOperation:(unsigned long long)operation;
- (id)tableView:(id)tableView objectValueForTableColumn:(NSTableColumn *)column
            row:(NSInteger)row;
@end

@protocol NSTableViewDelegate
@optional
- (NSCell *)tableView:(id)tableView dataCellForTableColumn:(NSTableColumn *)column
                  row:(NSInteger)row;
- (NSView *)tableView:(id)tableView viewForTableColumn:(NSTableColumn *)column
                  row:(NSInteger)row;
- (double)tableView:(id)tableView heightOfRow:(NSInteger)row;
- (BOOL)tableView:(id)tableView isGroupRow:(NSInteger)row;
- (BOOL)tableView:(id)tableView shouldSelectRow:(NSInteger)row;
- (NSIndexSet *)tableView:(id)tableView
    selectionIndexesForProposedSelection:(NSIndexSet *)proposedSelection;
- (void)tableViewSelectionDidChange:(id)notification;
- (BOOL)tableView:(id)tableView validateDrop:(id)info
     proposedRow:(NSInteger)row
    proposedDropOperation:(unsigned long long *)operation;
- (BOOL)tableView:(id)tableView acceptDrop:(id)info
              row:(NSInteger)row dropOperation:(unsigned long long)operation;
- (NSArray<NSTableViewRowAction *> *)tableView:(id)tableView
                          rowActionsForRow:(NSInteger)row
                                      edge:(NSInteger)edge;
@end

@interface NSTableView : NSControl {
@private
    // Tahoe's 50 table-view fields are not yet individually modeled. This
    // reserved span preserves the exact 0x4e0 base extent for subclasses.
    unsigned char _tableViewABITail[0x288];
}

@property (nonatomic, weak) id<NSTableViewDataSource> dataSource;
@property (nonatomic, weak) id<NSTableViewDelegate> delegate;
@property (nonatomic, readonly, copy) NSArray<NSTableColumn *> *tableColumns;
@property (nonatomic, retain) NSTableHeaderView *headerView;
@property (nonatomic) signed char rowActionsVisible;
@property (nonatomic, readonly) long long numberOfColumns;
@property (nonatomic, readonly) long long numberOfRows;
@property (nonatomic, readonly) long long selectedRow;
@property (nonatomic, readonly) long long selectedColumn;
@property (nonatomic, copy) NSArray *sortDescriptors;
@property (nonatomic) long long userInterfaceLayoutDirection;
@property (nonatomic) double rowHeight;
@property (nonatomic) BOOL allowsMultipleSelection;
@property (nonatomic) BOOL allowsEmptySelection;
@property (nonatomic, retain) NSColor *backgroundColor;
@property (nonatomic) unsigned long long gridStyleMask;
@property (nonatomic) NSSize intercellSpacing;
@property (nonatomic) BOOL usesAlternatingRowBackgroundColors;
@property (nonatomic) unsigned long long draggingDestinationFeedbackStyle;

- (void)addTableColumn:(NSTableColumn *)column;
- (void)removeTableColumn:(NSTableColumn *)column;
- (NSInteger)columnWithIdentifier:(id)identifier;
- (NSTableColumn *)tableColumnWithIdentifier:(id)identifier;
- (void)reloadData;
- (double)heightOfRow:(NSInteger)row;
- (NSRect)rectOfRow:(NSInteger)row;
- (NSRect)rectOfColumn:(NSInteger)column;
- (NSRange)rowsInRect:(NSRect)rect;
- (NSRange)columnsInRect:(NSRect)rect;
- (NSInteger)rowAtPoint:(NSPoint)point;
- (NSInteger)columnAtPoint:(NSPoint)point;
- (id)objectValueForTableColumn:(NSTableColumn *)column row:(NSInteger)row;
- (NSCell *)preparedCellAtColumn:(NSInteger)column row:(NSInteger)row;
- (NSView *)viewAtColumn:(NSInteger)column row:(NSInteger)row
          makeIfNecessary:(BOOL)makeIfNecessary;
- (NSView *)makeViewForTableColumn:(NSTableColumn *)column row:(NSInteger)row;
- (NSView *)makeViewWithIdentifier:(id)identifier owner:(id)owner;
- (void)registerNib:(id)nib forIdentifier:(id)identifier;
- (NSTableRowView *)rowViewAtRow:(NSInteger)row makeIfNecessary:(BOOL)make;
- (NSIndexSet *)selectedRowIndexes;
- (void)selectRow:(NSInteger)row byExtendingSelection:(BOOL)extend;
- (void)deselectRow:(NSInteger)row;
- (void)selectRowIndexes:(NSIndexSet *)indexes byExtendingSelection:(BOOL)extend;
- (NSIndexSet *)selectedColumnIndexes;
- (void)selectColumn:(NSInteger)column byExtendingSelection:(BOOL)extend;
- (void)selectColumnIndexes:(NSIndexSet *)indexes
       byExtendingSelection:(BOOL)extend;
- (void)deselectColumn:(NSInteger)column;
- (void)deselectAll:(id)sender;
- (void)selectAll:(id)sender;
- (void)setDropRow:(NSInteger)row dropOperation:(unsigned long long)operation;
- (NSInteger)dropRow;
- (unsigned long long)dropOperation;
- (unsigned long long)draggingEntered:(id)draggingInfo;
- (unsigned long long)draggingUpdated:(id)draggingInfo;
- (void)draggingExited:(id)draggingInfo;
- (BOOL)prepareForDragOperation:(id)draggingInfo;
- (BOOL)performDragOperation:(id)draggingInfo;
- (void)concludeDragOperation:(id)draggingInfo;
- (void)mouseDown:(id)event;
- (void)mouseDragged:(id)event;
- (void)mouseUp:(id)event;
- (NSArray<NSTableViewRowAction *> *)_editActionsForRow:(NSInteger)row
                                              actionEdge:(NSInteger)edge;
- (void)_performRowActionAtIndex:(NSInteger)actionIndex
                             row:(NSInteger)row edge:(NSInteger)edge;
- (signed char)wantsUpdateLayer;
- (void)updateLayer;
- (void)viewDidChangeEffectiveAppearance;
- (id)_preferredAppearance;
@end
