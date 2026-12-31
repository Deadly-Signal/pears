// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextFieldCell.h>
#import <AppKit/NSEdgeInsets.h>

@class NSArray, NSMutableArray, NSButtonCell, NSScrollView, NSTableView, NSWindow;

@interface NSComboBoxCell : NSTextFieldCell {
@private
    id _delegate;
    id _dataSource;
    NSMutableArray *_popUpList;
    NSRect *_cellFrame;
    struct {
        unsigned int usesDataSource : 1;
        unsigned int completes : 1;
        unsigned int buttonBordered : 1;
        unsigned int popUpIsUp : 1;
        unsigned int reserved : 1;
        unsigned int drawing : 1;
        unsigned int synchronizingSelection : 1;
        unsigned int needsUpdatedTextInsets : 1;
        unsigned int reserved1 : 8;
        unsigned int visibleItems : 16;
    } _cbcFlags;
    NSButtonCell *_buttonCell;
    NSTableView *_tableView;
    NSScrollView *_scrollView;
    NSWindow *_popUp;
    NSEdgeInsets _previousContentInsets;
}
- (instancetype)initTextCell:(NSString *)string;
- (id)delegate;
- (void)setDelegate:(id)delegate;
- (id)dataSource;
- (void)setDataSource:(id)source;
- (signed char)usesDataSource;
- (void)setUsesDataSource:(signed char)value;
- (signed char)completes;
- (void)setCompletes:(signed char)value;
@property (nonatomic) signed char hasVerticalScroller;
@property (nonatomic) NSSize intercellSpacing;
@property (nonatomic) double itemHeight;
@property (nonatomic, getter=isButtonBordered) signed char buttonBordered;
- (NSInteger)numberOfItems;
- (NSInteger)numberOfVisibleItems;
- (void)setNumberOfVisibleItems:(NSInteger)value;
- (NSArray *)objectValues;
- (id)objectValueOfSelectedItem;
- (NSInteger)indexOfSelectedItem;
- (void)addItemWithObjectValue:(id)value;
- (void)addItemsWithObjectValues:(NSArray *)values;
- (void)removeAllItems;
- (void)removeItemAtIndex:(NSInteger)index;
- (void)selectItemAtIndex:(NSInteger)index;
- (NSString *)completedString:(NSString *)string;
- (NSRect)titleRectForBounds:(NSRect)bounds;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
@end
