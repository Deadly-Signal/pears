// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <AppKit/NSEdgeInsets.h>

@class NSNumber;
@class NSColor;
@class NSArray;
@class NSNotification;
@class NSView;
@class NSAttributedString;
@class NSTextEncapsulation;
@class NSTextPhraseAnimationController;
@class NSToolbarItem;

@protocol _NSTextFieldHostingToolbarItem;

@protocol NSControlTextEditingDelegate <NSObject>
@optional
- (signed char)control:(id)control textShouldBeginEditing:(id)editor;
- (signed char)control:(id)control didFailToFormatString:(id)string errorDescription:(id)description;
- (void)control:(id)control didFailToValidatePartialString:(id)string errorDescription:(id)description;
- (signed char)control:(id)control isValidObject:(id)object;
- (signed char)control:(id)control textShouldEndEditing:(id)editor;
- (id)control:(id)control textView:(id)view completions:(id)completions
    forPartialWordRange:(NSRange)range indexOfSelectedItem:(NSInteger *)index;
- (signed char)control:(id)control textView:(id)view doCommandBySelector:(SEL)selector;
- (signed char)control:(id)control textView:(id)view shouldChangeTextInRange:(NSRange)range replacementString:(id)string;
- (void)controlTextDidBeginEditing:(NSNotification *)notification;
- (void)controlTextDidChange:(NSNotification *)notification;
- (void)controlTextDidEndEditing:(NSNotification *)notification;
@end

@protocol NSTextFieldDelegate <NSControlTextEditingDelegate>
@optional
- (id)textField:(id)field textView:(id)view candidates:(id)candidates
    forSelectedRange:(NSRange)range;
- (id)textField:(id)field textView:(id)view candidatesForSelectedRange:(NSRange)range;
- (signed char)textField:(id)field textView:(id)view
    shouldSelectCandidateAtIndex:(NSUInteger)index;
@end

FOUNDATION_EXPORT NSString * const NSControlTextDidEndEditingNotification;
FOUNDATION_EXPORT NSString * const NSControlTextDidChangeNotification;
FOUNDATION_EXPORT NSString * const NSControlTextDidBeginEditingNotification;

// Tahoe 26.7 x86-64 layout: 31 declared ivars, instance size 800 bytes.
// User-visible control state is inherited from NSControl or stored out of line.
@interface NSTextField : NSControl {
@private
    double _maxLayoutWidth;
    long long _maximumNumberOfLines;
    NSNumber *_layoutEngineWidth;
    NSNumber *_cachedLayoutEngineWidth;
    NSSize _cachedIntrinsicContentSize;
    unsigned long long _textAlignmentPolicy;
    long long _updateConstraintsPassCounter;
    unsigned long long _lineBreakStrategy;
    NSEdgeInsets _cachedLanguageAwareOutsets;
    NSTextEncapsulation *_textEncapsulation;
    signed char _shouldUpdateCachedLanguageAwareOutsets;
    signed char _shouldCheckCurrentContentsForBoundsOutsets;
    signed char _contentsRequiresBoundsOutsets;
    signed char _passwordAutofillDisabled;
    signed char _finishedFirstConstraintsPass;
    unsigned char _insideFormContext;
    SEL _errorAction;
    id _delegate;
    signed char __trackingMouseForCell;
    signed char _allowsWritingTools;
    signed char _allowsWritingToolsAffordance;
    signed char __isShowingTextSuggestions;
    signed char __searchSuggestionsFirstResponderOverrideEnabled;
    signed char __searchSuggestionsFirstResponderOverrideValue;
    NSString *_contentType;
    NSToolbarItem <_NSTextFieldHostingToolbarItem> *_hostingToolbarItem;
    long long __focusRingAnimationType;
    unsigned long long __allowsMultiPassIntrinsicContentSize;
    NSArray *_placeholderStrings;
    NSArray *_placeholderAttributedStrings;
    NSTextPhraseAnimationController *_animatedPlaceholderAnimationController;
}

+ (instancetype)textFieldWithString:(NSString *)string;
- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic, copy) NSString *placeholderString;
@property (nonatomic, copy) NSAttributedString *placeholderAttributedString;
@property (nonatomic, copy) NSAttributedString *attributedStringValue;
@property (nonatomic, copy) NSArray *placeholderStrings;
@property (nonatomic, copy) NSArray *placeholderAttributedStrings;
@property (nonatomic) long long maximumNumberOfLines;
@property (nonatomic, getter=isEditable) BOOL editable;
@property (nonatomic, getter=isSelectable) BOOL selectable;
@property (nonatomic, getter=isBezeled) BOOL bezeled;
@property (nonatomic, getter=isBordered) BOOL bordered;
@property (nonatomic) BOOL drawsBackground;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic, copy) NSColor *textColor;
@property (nonatomic) long long textAlignment;
@property (nonatomic) unsigned long long lineBreakStrategy;
@property (nonatomic) unsigned long long bezelStyle;
@property (nonatomic) unsigned long long controlSize;
@property (nonatomic, weak) id<NSTextFieldDelegate> delegate;
- (void)selectText:(id)sender;
- (void)textDidChange:(NSNotification *)notification;
- (void)textDidBeginEditing:(NSNotification *)notification;
- (void)textDidEndEditing:(NSNotification *)notification;
- (BOOL)textShouldBeginEditing:(id)editor;
- (BOOL)textShouldEndEditing:(id)editor;
- (BOOL)textView:(id)view shouldChangeTextInRange:(NSRange)range replacementString:(NSString *)string;
- (void)markedTextDidChange:(NSNotification *)notification;
- (void)textView:(id)view doCommandBySelector:(SEL)selector;
- (struct CGRect)drawingRectForBounds:(struct CGRect)bounds;
- (struct CGRect)titleRectForBounds:(struct CGRect)bounds;
@end
