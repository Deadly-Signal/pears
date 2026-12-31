// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSString.h>
#import <Foundation/NSRange.h>
#import <Foundation/NSGeometry.h>

@class NSFont;
@class NSAttributedString;
@class NSText;
@class NSTextContainer;
@class NSNotification;
@protocol NSTextDelegate <NSObject>
@optional
- (BOOL)textView:(NSText *)textView shouldChangeTextInRange:(NSRange)affectedCharRange
  replacementString:(NSString *)replacementString;
- (void)textDidChange:(NSNotification *)notification;
@end

@interface NSText : NSView {
@private
    id _ivars;
}

@property (nonatomic, copy) NSString *string;
@property (nonatomic, copy) NSAttributedString *attributedString;
@property (nonatomic, weak) id<NSTextDelegate> delegate;
@property (nonatomic, getter=isEditable) BOOL editable;
@property (nonatomic, getter=isSelectable) BOOL selectable;
@property (nonatomic, getter=isRichText) BOOL richText;
@property (nonatomic) BOOL importsGraphics;
@property (nonatomic, getter=isFieldEditor) BOOL fieldEditor;
@property (nonatomic) BOOL usesFontPanel;
@property (nonatomic) BOOL drawsBackground;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic, readonly, getter=isRulerVisible) BOOL rulerVisible;
@property (nonatomic) NSRange selectedRange;
@property (nonatomic, retain) NSFont *font;
@property (nonatomic, copy) NSColor *textColor;
@property (nonatomic) long long alignment;
@property (nonatomic) long long baseWritingDirection;
@property (nonatomic) NSSize maxSize;
@property (nonatomic) NSSize minSize;
@property (nonatomic, getter=isHorizontallyResizable) BOOL horizontallyResizable;
@property (nonatomic, getter=isVerticallyResizable) BOOL verticallyResizable;

- (instancetype)initWithFrame:(NSRect)frame;
- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)string;
- (void)replaceCharactersInRange:(NSRange)range withAttributedString:(NSAttributedString *)string;
- (void)replaceCharactersInRange:(NSRange)range withAttributedString:(NSAttributedString *)string;
- (void)replaceCharactersInRange:(NSRange)range withRTF:(NSData *)rtf;
- (void)replaceCharactersInRange:(NSRange)range withRTFD:(NSData *)rtfd;
- (BOOL)readRTFDFromFile:(NSString *)path;
- (BOOL)writeRTFDToFile:(NSString *)path atomically:(BOOL)atomically;
- (void)setFont:(NSFont *)font range:(NSRange)range;
- (void)setTextColor:(NSColor *)color range:(NSRange)range;
- (void)scrollRangeToVisible:(NSRange)range;
- (void)insertText:(id)string;
- (void)didChangeText;
- (void)copy:(id)sender;
- (void)cut:(id)sender;
- (void)paste:(id)sender;
- (void)deleteSelection:(id)sender;
- (void)alignLeft:(id)sender;
- (void)alignCenter:(id)sender;
- (void)alignRight:(id)sender;
- (void)selectAll:(id)sender;
- (void)toggleRuler:(id)sender;
- (NSString *)string;
- (void)setString:(NSString *)string;
- (void)changeSpelling:(id)sender;
- (void)checkSpelling:(id)sender;
- (void)ignoreSpelling:(id)sender;
- (void)delete:(id)sender;
- (void)showGuessPanel:(id)sender;
- (NSString *)RTFFromRange:(NSRange)range;
- (NSString *)RTFDFromRange:(NSRange)range;
@end
