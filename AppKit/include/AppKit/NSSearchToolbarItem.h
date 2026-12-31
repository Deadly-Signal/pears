// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSToolbar.h>

@class NSSearchField;
@protocol NSSearchToolbarItemDelegate;

@interface NSSearchToolbarItem : NSToolbarItem {
@private
    signed char _isEditing;
    signed char _forceVisbility;
    signed char _inTemporaryIconDisplayMode;
    __weak id _delegate;
    signed char _resignsFirstResponderWithCancel;
    signed char _allowsButtonRepresentation;
    signed char _usesNativeSearchField;
    signed char _usesBridgedSearchField;
    SEL _cancelButtonAction;
    id _cancelButtonTarget;
    double _minimumWidthForSearchFieldRepresentation;
    double _preferredWidthForSearchField;
}
@property (nonatomic, copy) NSString *stringValue;
@property (nonatomic, copy) NSString *placeholderString;
/// Human-readable toolbar label inherited by the toolbar item.
@property (nonatomic, copy) NSString *label;
@property (nonatomic, weak) id delegate;
@property (nonatomic, readonly) NSView *_view;
@property (nonatomic, readonly) signed char _usesNativeSearchField;
@property (nonatomic, readonly) signed char _usesBridgedSearchField;
@property (nonatomic, retain) id cancelButtonTarget;
@property (nonatomic) SEL cancelButtonAction;
@property (nonatomic) signed char allowsButtonRepresentation;
@property (nonatomic) double minimumWidthForSearchFieldRepresentation;
@property (nonatomic) double preferredWidthForSearchFieldRepresentation;
@property (nonatomic, retain) NSSearchField *searchField;
@property (nonatomic, retain) NSView *view;
@property (nonatomic) signed char resignsFirstResponderWithCancel;
@property (nonatomic) double preferredWidthForSearchField;
- (void)beginEditing;
- (void)endEditing;
- (void)cancel;
- (void)beginSearchInteraction;
- (void)beginSearchSession;
- (void)endSearchInteraction;
- (void)endSearchSession;
- (signed char)isEditing;
/// Internal bridge callbacks used to synchronize editing state with the field editor.
- (void)_bridgedSearchFieldDidBeginEditing;
- (void)_bridgedSearchFieldDidEndEditing;
- (void)updateVisualStateForEditingBegan;
- (void)updateVisualStateForEditingEnded;
@end
