// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextField.h>
#import <Foundation/NSNotification.h>

@class NSArray;
@class NSString;

FOUNDATION_EXPORT NSNotificationName const NSComboBoxSelectionDidChangeNotification;
FOUNDATION_EXPORT NSNotificationName const NSComboBoxSelectionIsChangingNotification;

@protocol NSComboBoxDataSource <NSObject>
@optional
- (NSInteger)numberOfItemsInComboBox:(id)comboBox;
- (id)comboBox:(id)comboBox objectValueForItemAtIndex:(NSInteger)index;
- (NSUInteger)comboBox:(id)comboBox indexOfItemWithStringValue:(NSString *)value;
- (NSString *)comboBox:(id)comboBox completedString:(NSString *)string;
@end

@protocol NSComboBoxDelegate <NSObject>
@optional
- (void)comboBoxSelectionDidChange:(id)notification;
- (void)comboBoxSelectionIsChanging:(id)notification;
- (void)comboBoxWillPopUp:(id)notification;
- (void)comboBoxWillDismiss:(id)notification;
- (NSString *)comboBox:(id)comboBox completedString:(NSString *)string;
@end

// Tahoe 26.7 x86-64 adds only _dataSource at offset 0x320.
@interface NSComboBox : NSTextField {
@private
    id<NSComboBoxDataSource> _dataSource;
}
- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic) signed char usesDataSource;
@property (nonatomic) signed char completes;
@property (nonatomic) signed char hasVerticalScroller;
@property (nonatomic) NSSize intercellSpacing;
@property (nonatomic) double itemHeight;
@property (nonatomic, getter=isButtonBordered) signed char buttonBordered;
@property (nonatomic, strong) id<NSComboBoxDataSource> dataSource;
@property (nonatomic, readonly) NSInteger numberOfItems;
@property (nonatomic, readonly) NSInteger indexOfSelectedItem;
@property (nonatomic, readonly) id objectValueOfSelectedItem;
@property (nonatomic, readonly, copy) NSArray *objectValues;
@property (nonatomic) NSInteger numberOfVisibleItems;
- (id)itemObjectValueAtIndex:(NSInteger)index;
- (void)addItemWithObjectValue:(id)value;
- (void)addItemsWithObjectValues:(NSArray *)values;
- (void)insertItemWithObjectValue:(id)value atIndex:(NSInteger)index;
- (void)removeItemAtIndex:(NSInteger)index;
- (void)removeItemWithObjectValue:(id)value;
- (void)removeAllItems;
- (NSInteger)indexOfItemWithObjectValue:(id)value;
- (void)selectItemAtIndex:(NSInteger)index;
- (void)selectItemWithObjectValue:(id)value;
- (void)deselectItemAtIndex:(NSInteger)index;
- (void)reloadData;
- (void)scrollItemAtIndexToTop:(NSInteger)index;
- (void)scrollItemAtIndexToVisible:(NSInteger)index;
- (void)noteNumberOfItemsChanged;
- (NSString *)comboBox:(id)cell completedString:(NSString *)string;
- (NSInteger)numberOfItemsInComboBoxCell:(id)cell;
- (id)comboBoxCell:(id)cell objectValueForItemAtIndex:(NSInteger)index;
- (NSUInteger)comboBoxCell:(id)cell indexOfItemWithStringValue:(NSString *)value;
- (void)comboBoxCellSelectionDidChange:(id)change;
- (void)comboBoxCellSelectionIsChanging:(id)change;
- (void)comboBoxCellWillPopUp:(id)notification;
- (void)comboBoxCellWillDismiss:(id)notification;
- (void)mouseDown:(id)event;
- (BOOL)acceptsFirstResponder;
- (BOOL)mouseDownCanMoveWindow;
- (NSInteger)numberOfRowsInTableView:(id)tableView;
- (id)tableView:(id)tableView objectValueForTableColumn:(id)column row:(NSInteger)row;
- (void)tableViewSelectionDidChange:(id)change;
@end
