// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTextFieldCell.h>
#import <Foundation/NSCharacterSet.h>

@class NSTrackingArea;
@protocol NSTokenFieldDelegate;

@protocol NSTokenFieldCellDelegate <NSObject>
@optional
- (id)tokenFieldCell:(id)cell completionsForSubstring:(NSString *)substring
        indexOfToken:(NSInteger)token indexOfSelectedItem:(NSInteger *)index;
- (id)tokenFieldCell:(id)cell representedObjectForEditingString:(NSString *)string;
- (id)tokenFieldCell:(id)cell editingStringForRepresentedObject:(id)object;
- (id)tokenFieldCell:(id)cell displayStringForRepresentedObject:(id)object;
- (BOOL)tokenFieldCell:(id)cell characterAtIndex:(NSUInteger)index
    shouldTerminateString:(NSString *)string;
- (NSArray *)tokenFieldCell:(id)cell shouldAddObjects:(NSArray *)objects
                     atIndex:(NSUInteger)index;
- (NSUInteger)tokenFieldCell:(id)cell styleForRepresentedObject:(id)object;
- (id)tokenFieldCell:(id)cell menuForRepresentedObject:(id)object;
- (BOOL)tokenFieldCell:(id)cell hasMenuForRepresentedObject:(id)object;
@end

@interface NSTokenFieldCell : NSTextFieldCell {
@private
    NSCharacterSet *_tokenizingCharacterSet;
    id _delegate;
    double _completionDelay;
    id _cache;
    id _defaultTerminator;
    id _trackingArea;
    id _lastCell;
    id _lastTextViewportElementView;
    NSRect _lastCellFrame;
    char *_autoCompleteCancel;
    struct {
        unsigned int _style:4; unsigned int _invalidCache:1;
        unsigned int _inDidChange:1; unsigned int _validationDisabled:1;
        unsigned int _reserved1:1; unsigned int _autoCompleteMode:2;
        unsigned int _inValidateEditing:1; unsigned int _performingDrop:1;
        unsigned int _reserved:20;
    } _tfcFlags;
}
@property (nonatomic) NSUInteger tokenStyle;
@property (nonatomic) double completionDelay;
@property (nonatomic, copy) NSCharacterSet *tokenizingCharacterSet;
@property (nonatomic, weak) id<NSTokenFieldCellDelegate> delegate;
+ (double)defaultCompletionDelay;
+ (NSCharacterSet *)defaultTokenizingCharacterSet;
- (BOOL)allowsEditingTokens;
- (BOOL)autoValidationDisabled;
- (void)setAutoValidationDisabled:(BOOL)disabled;
- (NSRange)rangeForUserCompletion;
- (void)textDidChange:(id)notification;
- (id)textView:(id)view completions:(id)completions
    forPartialWordRange:(NSRange)range indexOfSelectedItem:(NSInteger *)index;
@end
