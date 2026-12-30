// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

@class NSNumber;
@class NSColor;
@class NSArray;
@class NSAttributedString;
@class NSTextEncapsulation;
@class NSTextPhraseAnimationController;
@class NSToolbarItem;

// Tahoe 26.7 x86-64 layout: 31 declared ivars, instance size 800 bytes.
// User-visible control state is inherited from NSControl or stored out of line.
@interface NSTextField : NSControl {
@private
    double _maxLayoutWidth;
    long long _maximumNumberOfLines;
    NSNumber *_layoutEngineWidth;
    NSNumber *_cachedLayoutEngineWidth;
    struct { double width; double height; } _cachedIntrinsicContentSize;
    unsigned long long _textAlignmentPolicy;
    long long _updateConstraintsPassCounter;
    unsigned long long _lineBreakStrategy;
    struct { double top; double left; double bottom; double right; } _cachedLanguageAwareOutsets;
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
    NSToolbarItem *_hostingToolbarItem;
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
- (void)selectText:(id)sender;
@end
