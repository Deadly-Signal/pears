// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSIndexSet.h>

@class NSColor;
@class NSTableColumn;
@class NSCell;
@class NSView;

@protocol NSTableViewDataSource
- (NSInteger)numberOfRowsInTableView:(id)tableView;
@optional
- (id)tableView:(id)tableView objectValueForTableColumn:(NSTableColumn *)column
            row:(NSInteger)row;
@end

@protocol NSTableViewDelegate
@optional
- (NSCell *)tableView:(id)tableView dataCellForTableColumn:(NSTableColumn *)column
                  row:(NSInteger)row;
- (NSView *)tableView:(id)tableView viewForTableColumn:(NSTableColumn *)column
                  row:(NSInteger)row;
- (BOOL)tableView:(id)tableView shouldSelectRow:(NSInteger)row;
- (NSIndexSet *)tableView:(id)tableView
    selectionIndexesForProposedSelection:(NSIndexSet *)proposedSelection;
- (void)tableViewSelectionDidChange:(id)notification;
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
@property (nonatomic, readonly) long long numberOfRows;
@property (nonatomic, readonly) long long selectedRow;
@property (nonatomic) long long userInterfaceLayoutDirection;
@property (nonatomic) double rowHeight;
@property (nonatomic) BOOL allowsMultipleSelection;
@property (nonatomic) BOOL allowsEmptySelection;
@property (nonatomic, retain) NSColor *backgroundColor;

- (void)addTableColumn:(NSTableColumn *)column;
- (void)removeTableColumn:(NSTableColumn *)column;
- (void)reloadData;
- (id)objectValueForTableColumn:(NSTableColumn *)column row:(NSInteger)row;
- (NSCell *)preparedCellAtColumn:(NSInteger)column row:(NSInteger)row;
- (NSView *)viewAtColumn:(NSInteger)column row:(NSInteger)row
          makeIfNecessary:(BOOL)makeIfNecessary;
- (NSView *)makeViewForTableColumn:(NSTableColumn *)column row:(NSInteger)row;
- (NSView *)makeViewWithIdentifier:(id)identifier owner:(id)owner;
- (NSIndexSet *)selectedRowIndexes;
- (void)selectRowIndexes:(NSIndexSet *)indexes byExtendingSelection:(BOOL)extend;
- (void)deselectAll:(id)sender;
@end
