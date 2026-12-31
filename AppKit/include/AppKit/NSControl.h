// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSString.h>

@class NSAttributedString;
@class NSFont;
@class NSFormatter;
@class NSControlAuxiliary;
@class NSParagraphStyle;
@class NSDictionary;
@class _NSControlModel;
@class _NSControlStorage;

// Core value and target/action contract used by the desktop controls slice.
@interface NSControl : NSView {
@private
    NSControlAuxiliary *_aux;
    id _cell;
    struct __conFlags {
        unsigned int enabled : 1;
        unsigned int ignoreMultiClick : 1;
        unsigned int calcSize : 1;
        unsigned int drawingAncestor : 1;
        unsigned int ibReserved : 1;
        unsigned int updateCellFocus : 1;
        unsigned int allowsLogicalLayoutDirection : 1;
        unsigned int asmlwidth : 1;
        unsigned int hsmlwidth : 1;
        unsigned int dontValidate : 1;
        unsigned int allowsLogicalLayoutDirectionExplicitlySet : 1;
        unsigned int reserved : 21;
    } _conFlags;
    _NSControlModel *_model;
    _NSControlStorage *_storage;
    NSParagraphStyle *_cachedParagraphStyle;
    NSDictionary *_textAttributes;
    unsigned int _wasEverZeroCell : 1;
    unsigned int _cellFallbackReason : 2;
    unsigned int _checkedMustDelegateToCell : 1;
    unsigned int _mustDelegateToCell : 1;
    unsigned int _checkedClassNeedsNoCellMouseTracking : 1;
    unsigned int _classNeedsNoCellMouseTracking : 1;
    unsigned int _inToolbarWithIconAndLabel : 1;
}

- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic, weak) id target;
@property (nonatomic) SEL action;
@property (nonatomic) NSInteger tag;
@property (nonatomic, getter=isEnabled) BOOL enabled;
@property (nonatomic, getter=isContinuous) BOOL continuous;
@property (nonatomic, copy) id objectValue;
@property (nonatomic, copy) NSString *stringValue;
@property (nonatomic, copy) NSAttributedString *attributedStringValue;
@property (nonatomic, strong) NSFormatter *formatter;
@property (nonatomic, strong) NSFont *font;
@property (nonatomic) long long alignment;
- (double)doubleValue;
- (void)setDoubleValue:(double)value;
- (float)floatValue;
- (void)setFloatValue:(float)value;
- (NSInteger)integerValue;
- (void)setIntegerValue:(NSInteger)value;
- (int)intValue;
- (void)setIntValue:(int)value;
- (void)performClick:(id)sender;
- (NSString *)accessibilityTitle;
- (id)accessibilityValue;
- (id)accessibilityRole;
- (BOOL)isAccessibilityElement;
- (id)cell;
- (void)setCell:(id)cell;
- (void)mouseDown:(id)event;
- (BOOL)sendAction:(SEL)action to:(id)target;
- (void)updateCell:(id)cell;
- (void)validateEditing;
@end
