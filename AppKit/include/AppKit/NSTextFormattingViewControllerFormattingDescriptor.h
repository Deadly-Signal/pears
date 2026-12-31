// SPDX-License-Identifier: MIT
#import <AppKit/NSParagraphStyle.h>
#import <Foundation/Foundation.h>
@interface _NSTextFormattingViewControllerFormattingDescriptor : NSObject <NSCopying, NSSecureCoding, NSCoding> {
    NSArray *fonts;
    NSArray *textColors;
    NSArray *textBackgroundColors;
    double _lineHeightMultiple;
    signed char underlinePresent;
    signed char strikethroughPresent;
    long long _textAlignment;
    signed char _textAlignmentFullyJustified;
    NSSet *textLists;
    NSSet *_highlights;
    NSString *_formattingStyleKey;
    uintptr_t _formattingStyleKeyLayoutPadding;
    NSParagraphStyle *_paragraphStyle;
    signed char _hasBlockquote;
    signed char _canToggleBold;
    signed char _canToggleItalic;
}
@property (nonatomic, copy) NSArray *fonts;
@property (nonatomic, copy) NSArray *textColors;
@property (nonatomic, copy) NSArray *textBackgroundColors;
@property (nonatomic) double _lineHeightMultiple;
@property (nonatomic) signed char underlinePresent;
@property (nonatomic) signed char strikethroughPresent;
@property (nonatomic) long long _textAlignment;
@property (nonatomic) signed char _textAlignmentFullyJustified;
@property (nonatomic, copy) NSSet *textLists;
@property (nonatomic, copy) NSSet *_highlights;
@property (nonatomic, copy) NSString *_formattingStyleKey;
@property (nonatomic, retain) NSParagraphStyle *_paragraphStyle;
@property (nonatomic) signed char _hasBlockquote;
@property (nonatomic) signed char _canToggleBold;
@property (nonatomic) signed char _canToggleItalic;
@property (nonatomic, retain) id _fallbackFontInfo;
- (instancetype)initWithAttributes:(NSDictionary *)attributes;
- (instancetype)initWithString:(NSString *)string range:(NSRange)range;
- (void)setUpWith:(id)object;
@end
