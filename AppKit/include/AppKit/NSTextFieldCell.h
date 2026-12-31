// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSActionCell.h>
#import <AppKit/NSColor.h>

@class NSFont, NSTintConfiguration;
@class NSAttributedString, NSArray, NSString;
@protocol NSTextFieldVisualProvider;

@interface NSTextFieldCell : NSActionCell {
@protected
    NSColor *_backgroundColor;
    NSColor *_textColor;
    struct __tfFlags {
        unsigned int drawsBackground : 1;
        unsigned int bezelStyle : 3;
        unsigned int thcSortDirection : 2;
        unsigned int thcSortPriority : 4;
        unsigned int mini : 1;
        unsigned int textColorIgnoresNormalDisableFlag : 1;
        unsigned int textColorDisableFlag : 1;
        unsigned int thcForceHighlightForSort : 1;
        unsigned int invalidTextColor : 1;
        unsigned int notificationForMarkedText : 1;
        unsigned int inToolbar : 1;
        unsigned int calculatingPreferredAppearance : 1;
        unsigned int unused : 1;
        unsigned int allowTightening : 1;
        unsigned int thcHighlighted : 1;
        unsigned int shouldNotClipToBounds : 1;
        unsigned int allowsDefaultTightening : 1;
        unsigned int enableCP : 1;
        unsigned int automaticCompletionDisabled : 1;
        unsigned int determiningMenuItemTextColor : 1;
        unsigned int mouseInside : 1;
        unsigned int wantsContentAwareTypesettingLanguage : 1;
        unsigned int unused2 : 1;
        unsigned int controlViewIsTextField : 1;
        unsigned int reservedTextFieldCell : 2;
    } _tfFlags;
    NSFont *_cachedSynthesizedFont;
    id <NSTextFieldVisualProvider> _visualProvider;
    NSTintConfiguration *__sidebarTintConfiguration;
    signed char __forcedAppearanceBasedVisualProvider;
}
- (NSColor *)backgroundColor;
- (void)setBackgroundColor:(NSColor *)color;
- (BOOL)drawsBackground;
- (void)setDrawsBackground:(BOOL)draws;
- (NSColor *)textColor;
- (void)setTextColor:(NSColor *)color;
- (unsigned long long)bezelStyle;
- (void)setBezelStyle:(unsigned long long)style;
- (void)setEditable:(BOOL)editable;
- (void)setSelectable:(BOOL)selectable;
- (struct CGRect)drawingRectForBounds:(struct CGRect)bounds;
- (struct CGRect)titleRectForBounds:(struct CGRect)bounds;
- (void)drawWithFrame:(struct CGRect)frame inView:(id)view;
- (void)drawInteriorWithFrame:(struct CGRect)frame inView:(id)view;
- (NSString *)placeholderString;
- (void)setPlaceholderString:(NSString *)string;
- (NSAttributedString *)placeholderAttributedString;
- (void)setPlaceholderAttributedString:(NSAttributedString *)string;
- (NSArray *)allowedInputSourceLocales;
- (void)setAllowedInputSourceLocales:(NSArray *)locales;
- (BOOL)_wantsContentAwareTypesettingLanguage;
- (void)_setWantsContentAwareTypesettingLanguage:(BOOL)language;
@end
