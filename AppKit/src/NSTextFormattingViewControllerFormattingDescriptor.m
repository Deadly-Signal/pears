// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFormattingViewControllerFormattingDescriptor.h>
#import <objc/runtime.h>

static char fallbackFontInfoKey;

@implementation _NSTextFormattingViewControllerFormattingDescriptor
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init {
    if ((self = [super init])) {
        fonts = @[]; textColors = @[]; textBackgroundColors = @[];
        textLists = [NSSet set]; _highlights = [NSSet set];
        _formattingStyleKey = @""; _paragraphStyle = [NSParagraphStyle defaultParagraphStyle];
        _lineHeightMultiple = 1.0;
    }
    return self;
}
- (instancetype)initWithAttributes:(NSDictionary *)attributes {
    if ((self = [self init])) [self setUpWith:attributes];
    return self;
}
- (instancetype)initWithString:(NSString *)string range:(NSRange)range {
    if (!string) return [self init];
    NSUInteger length = string.length;
    if (range.location > length) range = NSMakeRange(length, 0);
    else if (range.length > length - range.location) range.length = length - range.location;
    return [self initWithAttributes:@{}];
}
- (NSArray *)fonts { return fonts; } - (void)setFonts:(NSArray *)v { fonts = [v copy] ?: @[]; }
- (NSArray *)textColors { return textColors; } - (void)setTextColors:(NSArray *)v { textColors = [v copy] ?: @[]; }
- (NSArray *)textBackgroundColors { return textBackgroundColors; } - (void)setTextBackgroundColors:(NSArray *)v { textBackgroundColors = [v copy] ?: @[]; }
- (double)_lineHeightMultiple { return _lineHeightMultiple; } - (void)set_lineHeightMultiple:(double)v { _lineHeightMultiple = v; }
- (signed char)underlinePresent { return underlinePresent; } - (void)setUnderlinePresent:(signed char)v { underlinePresent = v != 0; }
- (signed char)strikethroughPresent { return strikethroughPresent; } - (void)setStrikethroughPresent:(signed char)v { strikethroughPresent = v != 0; }
- (long long)_textAlignment { return _textAlignment; } - (void)set_textAlignment:(long long)v { _textAlignment = v; }
- (signed char)_textAlignmentFullyJustified { return _textAlignmentFullyJustified; } - (void)set_textAlignmentFullyJustified:(signed char)v { _textAlignmentFullyJustified = v != 0; }
- (NSSet *)textLists { return textLists; } - (void)setTextLists:(NSSet *)v { textLists = [v copy] ?: [NSSet set]; }
- (NSSet *)_highlights { return _highlights; } - (void)set_highlights:(NSSet *)v { _highlights = [v copy] ?: [NSSet set]; }
- (NSString *)_formattingStyleKey { return _formattingStyleKey; } - (void)set_formattingStyleKey:(NSString *)v { _formattingStyleKey = [v copy] ?: @""; }
- (NSParagraphStyle *)_paragraphStyle { return _paragraphStyle; } - (void)set_paragraphStyle:(NSParagraphStyle *)v { _paragraphStyle = v ?: [NSParagraphStyle defaultParagraphStyle]; }
- (signed char)_hasBlockquote { return _hasBlockquote; } - (void)set_hasBlockquote:(signed char)v { _hasBlockquote = v != 0; }
- (signed char)_canToggleBold { return _canToggleBold; } - (void)set_canToggleBold:(signed char)v { _canToggleBold = v != 0; }
- (signed char)_canToggleItalic { return _canToggleItalic; } - (void)set_canToggleItalic:(signed char)v { _canToggleItalic = v != 0; }
- (id)_fallbackFontInfo { return objc_getAssociatedObject(self, &fallbackFontInfoKey); }
- (void)set_fallbackFontInfo:(id)value {
    objc_setAssociatedObject(self, &fallbackFontInfoKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)setUpWith:(id)object {
    NSDictionary *attributes = nil;
    if ([object isKindOfClass:[NSDictionary class]]) {
        attributes = object;
    } else if ([object respondsToSelector:@selector(attributesAtIndex:effectiveRange:)] &&
               [object respondsToSelector:@selector(length)] && [object length] != 0) {
        NSRange effectiveRange = NSMakeRange(0, 0);
        attributes = [object attributesAtIndex:0 effectiveRange:&effectiveRange];
    } else if ([object respondsToSelector:@selector(attributes)]) {
        id candidate = [object performSelector:@selector(attributes)];
        if ([candidate isKindOfClass:[NSDictionary class]]) attributes = candidate;
    }
    if (!attributes) return;

    id font = attributes[@"NSFont"];
    id foreground = attributes[@"NSColor"] ?: attributes[@"NSForegroundColor"];
    id background = attributes[@"NSBackgroundColor"];
    id paragraph = attributes[@"NSParagraphStyle"];
    id underline = attributes[@"NSUnderline"];
    id strikethrough = attributes[@"NSStrikethrough"];
    if (font) self.fonts = @[font];
    if (foreground) self.textColors = @[foreground];
    if (background) self.textBackgroundColors = @[background];
    if ([paragraph isKindOfClass:[NSParagraphStyle class]]) {
        self._paragraphStyle = paragraph;
        self._textAlignment = [paragraph respondsToSelector:@selector(alignment)] ? (long long)[paragraph alignment] : 0;
        self._lineHeightMultiple = [paragraph respondsToSelector:@selector(lineHeightMultiple)] ? [paragraph lineHeightMultiple] : 1.0;
    }
    if ([underline respondsToSelector:@selector(boolValue)]) self.underlinePresent = [underline boolValue];
    if ([strikethrough respondsToSelector:@selector(boolValue)]) self.strikethroughPresent = [strikethrough boolValue];
}
- (id)copyWithZone:(NSZone *)zone {
    (void)zone;
    _NSTextFormattingViewControllerFormattingDescriptor *copy = [[self class] new];
    copy.fonts = fonts; copy.textColors = textColors; copy.textBackgroundColors = textBackgroundColors;
    copy._lineHeightMultiple = _lineHeightMultiple; copy.underlinePresent = underlinePresent;
    copy.strikethroughPresent = strikethroughPresent; copy._textAlignment = _textAlignment;
    copy._textAlignmentFullyJustified = _textAlignmentFullyJustified; copy.textLists = textLists;
    copy._highlights = _highlights; copy._formattingStyleKey = _formattingStyleKey;
    copy._paragraphStyle = _paragraphStyle; copy._hasBlockquote = _hasBlockquote;
    copy._canToggleBold = _canToggleBold; copy._canToggleItalic = _canToggleItalic;
    return copy;
}
- (BOOL)isEqual:(id)object {
    if (object == self) return YES;
    if (![object isKindOfClass:[self class]]) return NO;
    _NSTextFormattingViewControllerFormattingDescriptor *o = object;
    return [fonts isEqual:o->fonts] && [textColors isEqual:o->textColors] &&
        [textBackgroundColors isEqual:o->textBackgroundColors] &&
        _lineHeightMultiple == o->_lineHeightMultiple && underlinePresent == o->underlinePresent &&
        strikethroughPresent == o->strikethroughPresent && _textAlignment == o->_textAlignment &&
        _textAlignmentFullyJustified == o->_textAlignmentFullyJustified && [textLists isEqual:o->textLists] &&
        [_highlights isEqual:o->_highlights] && [_formattingStyleKey isEqual:o->_formattingStyleKey] &&
        [_paragraphStyle isEqual:o->_paragraphStyle] && _hasBlockquote == o->_hasBlockquote &&
        _canToggleBold == o->_canToggleBold && _canToggleItalic == o->_canToggleItalic;
}
- (NSUInteger)hash { return fonts.hash ^ textColors.hash ^ textLists.hash ^ (NSUInteger)_textAlignment; }
- (void)encodeWithCoder:(NSCoder *)c {
    [c encodeObject:fonts forKey:@"fonts"]; [c encodeObject:textColors forKey:@"textColors"];
    [c encodeObject:textBackgroundColors forKey:@"textBackgroundColors"];
    [c encodeDouble:_lineHeightMultiple forKey:@"lineHeight"];
    [c encodeBool:underlinePresent forKey:@"underline"]; [c encodeBool:strikethroughPresent forKey:@"strike"];
    [c encodeInt64:_textAlignment forKey:@"alignment"]; [c encodeBool:_textAlignmentFullyJustified forKey:@"justified"];
    [c encodeObject:textLists forKey:@"textLists"]; [c encodeObject:_highlights forKey:@"highlights"];
    [c encodeObject:_formattingStyleKey forKey:@"styleKey"]; [c encodeObject:_paragraphStyle forKey:@"paragraph"];
    [c encodeBool:_hasBlockquote forKey:@"blockquote"]; [c encodeBool:_canToggleBold forKey:@"bold"];
    [c encodeBool:_canToggleItalic forKey:@"italic"];
}
- (instancetype)initWithCoder:(NSCoder *)c {
    if ((self = [self init])) {
        self.fonts = [c decodeObjectOfClass:[NSArray class] forKey:@"fonts"];
        self.textColors = [c decodeObjectOfClass:[NSArray class] forKey:@"textColors"];
        self.textBackgroundColors = [c decodeObjectOfClass:[NSArray class] forKey:@"textBackgroundColors"];
        _lineHeightMultiple = [c decodeDoubleForKey:@"lineHeight"];
        underlinePresent = [c decodeBoolForKey:@"underline"]; strikethroughPresent = [c decodeBoolForKey:@"strike"];
        _textAlignment = [c decodeInt64ForKey:@"alignment"]; _textAlignmentFullyJustified = [c decodeBoolForKey:@"justified"];
        textLists = [c decodeObjectOfClass:[NSSet class] forKey:@"textLists"] ?: [NSSet set];
        _highlights = [c decodeObjectOfClass:[NSSet class] forKey:@"highlights"] ?: [NSSet set];
        _formattingStyleKey = [c decodeObjectOfClass:[NSString class] forKey:@"styleKey"] ?: @"";
        _paragraphStyle = [c decodeObjectOfClass:[NSParagraphStyle class] forKey:@"paragraph"] ?: [NSParagraphStyle defaultParagraphStyle];
        _hasBlockquote = [c decodeBoolForKey:@"blockquote"]; _canToggleBold = [c decodeBoolForKey:@"bold"];
        _canToggleItalic = [c decodeBoolForKey:@"italic"];
    }
    return self;
}
@end
