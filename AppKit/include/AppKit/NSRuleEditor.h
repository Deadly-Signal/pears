// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <AppKit/NSButtonCell.h>
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>

@class NSPredicate;
@class NSViewAnimation;

@protocol NSRuleEditorDelegate <NSObject>
@optional
- (NSInteger)ruleEditor:(id)editor numberOfChildrenForCriterion:(id)criterion withRowType:(NSUInteger)rowType;
- (id)ruleEditor:(id)editor child:(NSInteger)index forCriterion:(id)criterion withRowType:(NSUInteger)rowType;
- (id)ruleEditor:(id)editor displayValueForCriterion:(id)criterion inRow:(NSInteger)row;
- (BOOL)ruleEditor:(id)editor predicatePartsForCriterion:(id)criterion withDisplayValue:(id)value inRow:(NSInteger)row;
@end

@interface NSRuleEditorButtonCell : NSButtonCell
- (void)setRuleEditorButtonType:(NSInteger)type;
@end
@interface NSRuleEditorPopupButton : NSPopUpButton
@end
@interface NSRuleEditorViewSlice : NSView
@end
@interface NSRuleEditorViewSliceRow : NSRuleEditorViewSlice {
@private
    NSMutableArray *_ruleOptionViews;
    NSMutableArray *_ruleOptionFrames;
    NSMutableArray *_correspondingRuleItems;
    NSMutableArray *_ruleOptionInitialViewFrames;
    NSView *_bannerView;
    NSButton *_addButton;
    NSButton *_subtractButton;
    NSInteger _rowType;
    NSInteger _plusButtonRowType;
    struct { unsigned int editable:1, horizontalLayoutWasInvalidated:1, reserved:30; } _sliceRowFlags;
    id _sliceRowReserved;
}
- (void)_setRowType:(NSUInteger)type;
- (NSUInteger)_rowType;
- (BOOL)isEditable;
- (void)setEditable:(signed char)value;
@end

@interface NSRuleEditor : NSControl {
@private
    id _ruleDataSource;
    id _ruleDelegate;
    NSIndexSet *_draggingRows;
    NSMutableArray *_rowCache;
    NSView *_slicesHolder;
    NSMutableArray *_slices;
    double _sliceHeight;
    double _alignmentGridWidth;
    NSInteger _subviewIndexOfDropLine;
    id _dropLineView;
    NSViewAnimation *_currentAnimation;
    NSString *_stringsFileName;
    id _standardLocalizer;
    id _headerLocalizer;
    NSPredicate *_predicate;
    NSInteger _nestingMode;
    struct { unsigned int elideUpdating:1, lastAlternateKeyValue:1, extendedDelegateCalls:1, editable:1, settingSize:1, suppressKeyDown:1, dropWasSuccessful:1, delegateWantsValidation:1, disallowEmpty:1, lastDrewWithFRAppearance:1, allowsEmptyCompoundRows:1, dropChangedRowCount:1, reserved:20; } _ruleEditorFlags;
    NSString *_typeKeyPath;
    NSString *_itemsKeyPath;
    NSString *_valuesKeyPath;
    NSString *_subrowsArrayKeyPath;
    Class _rowClass;
    id _boundArrayOwner;
    NSString *_boundArrayKeyPath;
    NSInteger _lastRow;
}
- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic, weak) id<NSRuleEditorDelegate> delegate;
@property (nonatomic, copy) NSString *formattingStringsFilename;
@property (nonatomic, copy) NSDictionary *formattingDictionary;
@property NSUInteger nestingMode;
@property double rowHeight;
@property (getter=isEditable) signed char editable;
@property signed char canRemoveAllRows;
@property (nonatomic, readonly) NSPredicate *predicate;
@property (nonatomic, readonly) NSInteger numberOfRows;
@property (nonatomic, readonly, copy) NSIndexSet *selectedRowIndexes;
@property Class rowClass;
@property (copy) NSString *rowTypeKeyPath;
@property (copy) NSString *subrowsKeyPath;
@property (copy) NSString *criteriaKeyPath;
@property (copy) NSString *displayValuesKeyPath;
- (NSArray *)criteriaForRow:(NSInteger)row;
- (NSArray *)displayValuesForRow:(NSInteger)row;
- (NSInteger)rowForDisplayValue:(id)value;
- (NSUInteger)rowTypeForRow:(NSInteger)row;
- (NSInteger)parentRowForRow:(NSInteger)row;
- (NSIndexSet *)subrowIndexesForRow:(NSInteger)row;
- (NSPredicate *)predicateForRow:(NSInteger)row;
- (void)reloadCriteria;
- (void)reloadPredicate;
- (void)addRow:(id)sender;
- (void)insertRowAtIndex:(NSInteger)index withType:(NSUInteger)type asSubrowOfRow:(NSInteger)row animate:(signed char)animate;
- (void)removeRowAtIndex:(NSInteger)index;
- (void)removeRowsAtIndexes:(NSIndexSet *)indexes includeSubrows:(signed char)subrows;
- (void)setCriteria:(NSArray *)criteria andDisplayValues:(NSArray *)values forRowAtIndex:(NSInteger)index;
- (void)selectRowIndexes:(NSIndexSet *)indexes byExtendingSelection:(signed char)extend;
@end
