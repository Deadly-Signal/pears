// SPDX-License-Identifier: MIT
// Test-only UIFoundation shim for checking our custom AppKit in a disposable
// guest. It is not part of the shipped AppKit and deliberately provides only
// the UIFoundation surface our AppKit references directly:
// NSFont (+NSFontDescriptor), NSParagraphStyle (+NSMutableParagraphStyle),
// NSTextStorage, and NSTextAttachment.

#import <Foundation/Foundation.h>
#import <CoreText/CoreText.h>
#import <CoreGraphics/CoreGraphics.h>
#import <objc/message.h>

// TODO(test-only): this shim covers only the API surface our AppKit calls for
// the first-window smoke test; it is not a complete UIFoundation.

enum {
    NSTextStorageEditedAttributes = 1 << 0,
    NSTextStorageEditedCharacters = 1 << 1
};

#pragma mark - NSFontDescriptor

#define SHIM_NSFontNameAttribute ((NSString *)kCTFontNameAttribute)
#define SHIM_NSFontSizeAttribute ((NSString *)kCTFontSizeAttribute)
#define SHIM_NSFontFamilyAttribute ((NSString *)kCTFontFamilyNameAttribute)
#define SHIM_NSFontTraitsAttribute ((NSString *)kCTFontTraitsAttribute)
#define SHIM_NSFontSymbolicTrait ((NSString *)kCTFontSymbolicTrait)

@interface NSFontDescriptor : NSObject <NSCopying, NSSecureCoding>
+ (instancetype)fontDescriptorWithFontAttributes:(NSDictionary *)attributes;
+ (instancetype)fontDescriptorWithName:(NSString *)fontName size:(CGFloat)size;
@property (readonly, copy) NSString *postscriptName;
@property (readonly) CGFloat pointSize;
@property (readonly) unsigned int symbolicTraits;
@property (readonly, copy) NSDictionary *fontAttributes;
- (id)objectForKey:(NSString *)attribute;
- (NSFontDescriptor *)fontDescriptorByAddingAttributes:(NSDictionary *)attributes;
- (NSFontDescriptor *)fontDescriptorWithSymbolicTraits:(unsigned int)traits;
- (NSFontDescriptor *)fontDescriptorWithSymbolicTraits:(unsigned int)traits mask:(unsigned int)mask;
- (NSFontDescriptor *)fontDescriptorWithSize:(CGFloat)newPointSize;
- (NSFontDescriptor *)fontDescriptorWithFace:(NSString *)newFace;
- (NSFontDescriptor *)fontDescriptorWithFamily:(NSString *)newFamily;
@end

@implementation NSFontDescriptor {
    NSDictionary *_attributes;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (instancetype)_initWithAttributes:(NSDictionary *)attributes
{
    self = [super init];
    if (self) _attributes = [attributes copy] ?: @{};
    return self;
}

+ (instancetype)fontDescriptorWithFontAttributes:(NSDictionary *)attributes
{
    return [[self alloc] _initWithAttributes:attributes];
}

+ (instancetype)fontDescriptorWithName:(NSString *)fontName size:(CGFloat)size
{
    return [self fontDescriptorWithFontAttributes:@{
        SHIM_NSFontNameAttribute: fontName ?: @"",
        SHIM_NSFontSizeAttribute: @(size),
    }];
}

- (NSDictionary *)fontAttributes { return _attributes; }
- (id)objectForKey:(NSString *)attribute { return _attributes[attribute]; }

- (NSString *)postscriptName
{
    id n = _attributes[SHIM_NSFontNameAttribute];
    return [n isKindOfClass:[NSString class]] ? n : nil;
}

- (CGFloat)pointSize
{
    id s = _attributes[SHIM_NSFontSizeAttribute];
    return [s respondsToSelector:@selector(doubleValue)] ? [s doubleValue] : 0.0;
}

- (unsigned int)symbolicTraits
{
    id traits = _attributes[SHIM_NSFontTraitsAttribute];
    if ([traits isKindOfClass:[NSDictionary class]]) {
        id sym = traits[SHIM_NSFontSymbolicTrait];
        if ([sym respondsToSelector:@selector(unsignedIntValue)])
            return [sym unsignedIntValue];
    }
    id top = _attributes[SHIM_NSFontSymbolicTrait];
    return [top respondsToSelector:@selector(unsignedIntValue)] ? [top unsignedIntValue] : 0;
}

- (NSFontDescriptor *)fontDescriptorByAddingAttributes:(NSDictionary *)attributes
{
    NSMutableDictionary *merged = [_attributes mutableCopy] ?: [NSMutableDictionary dictionary];
    if (attributes != nil) [merged addEntriesFromDictionary:attributes];
    return [NSFontDescriptor fontDescriptorWithFontAttributes:merged];
}

- (NSFontDescriptor *)fontDescriptorWithSymbolicTraits:(unsigned int)traits
{
    NSMutableDictionary *merged = [_attributes mutableCopy] ?: [NSMutableDictionary dictionary];
    NSMutableDictionary *traitsDict = [merged[SHIM_NSFontTraitsAttribute] mutableCopy];
    if (traitsDict == nil) traitsDict = [NSMutableDictionary dictionary];
    traitsDict[SHIM_NSFontSymbolicTrait] = @(traits);
    merged[SHIM_NSFontTraitsAttribute] = traitsDict;
    merged[SHIM_NSFontSymbolicTrait] = @(traits);
    return [NSFontDescriptor fontDescriptorWithFontAttributes:merged];
}

- (NSFontDescriptor *)fontDescriptorWithSymbolicTraits:(unsigned int)traits mask:(unsigned int)mask
{
    unsigned int current = [self symbolicTraits];
    return [self fontDescriptorWithSymbolicTraits:(current & ~mask) | (traits & mask)];
}

- (NSFontDescriptor *)fontDescriptorWithSize:(CGFloat)newPointSize
{
    return [self fontDescriptorByAddingAttributes:@{ SHIM_NSFontSizeAttribute: @(newPointSize) }];
}

- (NSFontDescriptor *)fontDescriptorWithFace:(NSString *)newFace
{
    return [self fontDescriptorByAddingAttributes:@{ SHIM_NSFontNameAttribute: newFace ?: @"" }];
}

- (NSFontDescriptor *)fontDescriptorWithFamily:(NSString *)newFamily
{
    return [self fontDescriptorByAddingAttributes:@{ SHIM_NSFontFamilyAttribute: newFamily ?: @"" }];
}

- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }

- (BOOL)isEqual:(id)object
{
    if (self == object) return YES;
    if (![object isKindOfClass:[NSFontDescriptor class]]) return NO;
    return [_attributes isEqualToDictionary:((NSFontDescriptor *)object)->_attributes];
}

- (NSUInteger)hash { return [_attributes hash]; }

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_attributes forKey:@"attributes"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    id attributes = [coder decodeObjectOfClass:[NSDictionary class] forKey:@"attributes"];
    return [self _initWithAttributes:attributes];
}

@end

#pragma mark - NSFont

@interface NSFont : NSObject <NSCopying, NSSecureCoding>
+ (instancetype)systemFontOfSize:(CGFloat)fontSize;
+ (instancetype)boldSystemFontOfSize:(CGFloat)fontSize;
+ (instancetype)monospacedSystemFontOfSize:(CGFloat)fontSize weight:(CGFloat)weight;
+ (instancetype)userFontOfSize:(CGFloat)fontSize;
+ (instancetype)fontWithName:(NSString *)fontName size:(CGFloat)fontSize;
+ (instancetype)fontWithDescriptor:(NSFontDescriptor *)descriptor size:(CGFloat)fontSize;
+ (instancetype)fontWithCTFont:(CTFontRef)ctFont;
@property (readonly) CGFloat pointSize;
@property (readonly, copy) NSString *fontName;
@property (readonly, copy) NSString *familyName;
@property (readonly, copy) NSString *displayName;
@property (readonly, copy) NSFontDescriptor *fontDescriptor;
@property (readonly) CGFloat ascender;
@property (readonly) CGFloat descender;
@property (readonly) CGFloat leading;
@property (readonly) CGFloat capHeight;
@property (readonly) CGFloat xHeight;
@property (readonly) CGSize maximumAdvancement;
@property (readonly) CGFloat underlinePosition;
@property (readonly) CGFloat underlineThickness;
@property (readonly) CGFloat italicAngle;
@property (readonly) NSUInteger numberOfGlyphs;
@property (readonly) BOOL isFixedPitch;
@property (readonly) CGRect boundingRectForFont;
@property (readonly) CTFontRef CTFont;
@end

@implementation NSFont {
    CTFontRef _ctFont;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (instancetype)_initWithCTFont:(CTFontRef)ctFont
{
    if (ctFont == NULL) return nil;
    self = [super init];
    if (self) _ctFont = (CTFontRef)CFRetain(ctFont);
    return self;
}

- (void)dealloc
{
    if (_ctFont != NULL) CFRelease(_ctFont);
}

+ (instancetype)fontWithCTFont:(CTFontRef)ctFont
{
    return [[self alloc] _initWithCTFont:ctFont];
}

+ (instancetype)fontWithName:(NSString *)fontName size:(CGFloat)fontSize
{
    if (fontName == nil) return nil;
    if (!(fontSize > 0.0)) fontSize = 12.0;
    CTFontRef f = CTFontCreateWithName((__bridge CFStringRef)fontName, fontSize, NULL);
    if (f == NULL) return nil;
    NSFont *result = [[self alloc] _initWithCTFont:f];
    CFRelease(f);
    return result;
}

+ (instancetype)_uiFont:(CTFontUIFontType)type size:(CGFloat)size
{
    if (!(size > 0.0)) size = 13.0;
    CTFontRef f = CTFontCreateUIFontForLanguage(type, size, NULL);
    if (f == NULL) f = CTFontCreateWithName(CFSTR("Helvetica"), size, NULL);
    if (f == NULL) f = CTFontCreateWithName(CFSTR("Times-Roman"), size, NULL);
    if (f == NULL) return nil;
    NSFont *result = [[self alloc] _initWithCTFont:f];
    CFRelease(f);
    return result;
}

+ (instancetype)systemFontOfSize:(CGFloat)fontSize
{
    return [self _uiFont:kCTFontUIFontSystem size:fontSize];
}

+ (instancetype)boldSystemFontOfSize:(CGFloat)fontSize
{
    return [self _uiFont:kCTFontUIFontEmphasizedSystem size:fontSize];
}

+ (instancetype)monospacedSystemFontOfSize:(CGFloat)fontSize weight:(CGFloat)weight
{
    (void)weight;
    NSFont *font = nil;
    if (fontSize > 0.0) {
        CTFontRef f = CTFontCreateUIFontForLanguage(kCTFontUIFontUserFixedPitch, fontSize, NULL);
        if (f == NULL) f = CTFontCreateWithName(CFSTR("Menlo"), fontSize, NULL);
        if (f == NULL) f = CTFontCreateWithName(CFSTR("Monaco"), fontSize, NULL);
        if (f == NULL) f = CTFontCreateWithName(CFSTR("Courier"), fontSize, NULL);
        if (f != NULL) {
            font = [[self alloc] _initWithCTFont:f];
            CFRelease(f);
        }
    }
    return font ?: [self systemFontOfSize:fontSize];
}

+ (instancetype)userFontOfSize:(CGFloat)fontSize
{
    return [self _uiFont:kCTFontUIFontUser size:fontSize];
}

+ (instancetype)fontWithDescriptor:(NSFontDescriptor *)descriptor size:(CGFloat)fontSize
{
    CGFloat size = fontSize;
    if (!(size > 0.0) && descriptor != nil) size = [descriptor pointSize];
    if (!(size > 0.0)) size = 12.0;
    if (descriptor != nil) {
        NSString *name = [descriptor postscriptName];
        if (name.length > 0) {
            NSFont *font = [self fontWithName:name size:size];
            if (font != nil) return font;
        }
        id family = [descriptor objectForKey:SHIM_NSFontFamilyAttribute];
        if ([family isKindOfClass:[NSString class]] && [(NSString *)family length] > 0) {
            NSFont *font = [self fontWithName:family size:size];
            if (font != nil) return font;
        }
    }
    return [self systemFontOfSize:size];
}

- (CTFontRef)CTFont { return _ctFont; }

- (NSString *)fontName
{
    CFStringRef s = CTFontCopyPostScriptName(_ctFont);
    return s ? (__bridge_transfer NSString *)s : nil;
}

- (NSString *)familyName
{
    CFStringRef s = CTFontCopyFamilyName(_ctFont);
    return s ? (__bridge_transfer NSString *)s : nil;
}

- (NSString *)displayName
{
    CFStringRef s = CTFontCopyFullName(_ctFont);
    return s ? (__bridge_transfer NSString *)s : nil;
}

- (CGFloat)pointSize { return CTFontGetSize(_ctFont); }
- (CGFloat)ascender { return CTFontGetAscent(_ctFont); }
- (CGFloat)descender { return -CTFontGetDescent(_ctFont); }
- (CGFloat)leading { return CTFontGetLeading(_ctFont); }
- (CGFloat)capHeight { return CTFontGetCapHeight(_ctFont); }
- (CGFloat)xHeight { return CTFontGetXHeight(_ctFont); }
- (CGFloat)underlinePosition { return CTFontGetUnderlinePosition(_ctFont); }
- (CGFloat)underlineThickness { return CTFontGetUnderlineThickness(_ctFont); }
- (CGFloat)italicAngle { return CTFontGetSlantAngle(_ctFont); }
- (NSUInteger)numberOfGlyphs { return (NSUInteger)CTFontGetGlyphCount(_ctFont); }
- (CGRect)boundingRectForFont { return CTFontGetBoundingBox(_ctFont); }

- (CGSize)maximumAdvancement
{
    CGRect box = CTFontGetBoundingBox(_ctFont);
    return CGSizeMake(box.size.width, box.size.height);
}

- (BOOL)isFixedPitch
{
    CTFontSymbolicTraits t = CTFontGetSymbolicTraits(_ctFont);
    return (t & kCTFontTraitMonoSpace) != 0;
}

- (NSFontDescriptor *)fontDescriptor
{
    NSString *name = [self fontName] ?: @"";
    NSString *family = [self familyName] ?: @"";
    CTFontSymbolicTraits traits = CTFontGetSymbolicTraits(_ctFont);
    NSMutableDictionary *attributes = [NSMutableDictionary dictionary];
    attributes[SHIM_NSFontNameAttribute] = name;
    attributes[SHIM_NSFontFamilyAttribute] = family;
    attributes[SHIM_NSFontSizeAttribute] = @([self pointSize]);
    attributes[SHIM_NSFontTraitsAttribute] = @{ SHIM_NSFontSymbolicTrait: @((unsigned int)traits) };
    attributes[SHIM_NSFontSymbolicTrait] = @((unsigned int)traits);
    return [NSFontDescriptor fontDescriptorWithFontAttributes:attributes];
}

- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }

- (BOOL)isEqual:(id)object
{
    if (self == object) return YES;
    if (![object isKindOfClass:[NSFont class]]) return NO;
    NSFont *other = object;
    if (CTFontGetSize(_ctFont) != CTFontGetSize(other->_ctFont)) return NO;
    NSString *a = [self fontName];
    NSString *b = [other fontName];
    return a == b || [a isEqualToString:b];
}

- (NSUInteger)hash
{
    return (NSUInteger)([self pointSize] * 100.0) ^ [[self fontName] hash];
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:[self fontName] forKey:@"fontName"];
    [coder encodeDouble:[self pointSize] forKey:@"pointSize"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSString *name = [coder decodeObjectOfClass:[NSString class] forKey:@"fontName"];
    double size = [coder decodeDoubleForKey:@"pointSize"];
    return [NSFont fontWithName:name size:size];
}

@end

#pragma mark - NSParagraphStyle

@interface NSParagraphStyle : NSObject <NSCopying, NSMutableCopying, NSSecureCoding> {
@protected
    double _lineSpacing, _paragraphSpacing, _headIndent, _tailIndent;
    double _firstLineHeadIndent, _minimumLineHeight, _maximumLineHeight;
    double _lineHeightMultiple, _paragraphSpacingBefore, _defaultTabInterval;
    double _tighteningFactor;
    long long _alignment, _lineBreakMode, _baseWritingDirection, _headerLevel;
    long long _lineBreakStrategy;
    float _hyphenationFactor;
    BOOL _allowsDefaultTightening, _usesDefaultHyphenation, _allowsHangingPunctuation;
    NSArray *_tabStops, *_textLists, *_textBlocks;
    NSString *_codeBlockLanguageHint;
    long long _listIntentOrdinal;
}
+ (NSParagraphStyle *)defaultParagraphStyle;
@property (readonly) double lineSpacing;
@property (readonly) double paragraphSpacing;
@property (readonly) long long alignment;
@property (readonly) double headIndent;
@property (readonly) double tailIndent;
@property (readonly) double firstLineHeadIndent;
@property (readonly) double minimumLineHeight;
@property (readonly) double maximumLineHeight;
@property (readonly) long long lineBreakMode;
@property (readonly) long long baseWritingDirection;
@property (readonly) double lineHeightMultiple;
@property (readonly) double paragraphSpacingBefore;
@property (readonly) float hyphenationFactor;
@property (readonly) double defaultTabInterval;
@property (readonly, copy) NSArray *tabStops;
@property (readonly) BOOL allowsDefaultTighteningForTruncation;
@property (readonly) double tighteningFactorForTruncation;
@property (readonly) long long lineBreakStrategy;
@property (readonly) BOOL usesDefaultHyphenation;
@property (readonly) long long headerLevel;
@property (readonly, copy) NSArray *textLists;
@property (readonly, copy) NSArray *textBlocks;
@property (readonly) BOOL allowsHangingPunctuation;
@property (readonly) long long listIntentOrdinal;
@property (readonly, copy) NSString *codeBlockIntentLanguageHint;
@end

@interface NSMutableParagraphStyle : NSParagraphStyle
- (void)setLineSpacing:(double)v;
- (void)setParagraphSpacing:(double)v;
- (void)setAlignment:(long long)v;
- (void)setHeadIndent:(double)v;
- (void)setTailIndent:(double)v;
- (void)setFirstLineHeadIndent:(double)v;
- (void)setMinimumLineHeight:(double)v;
- (void)setMaximumLineHeight:(double)v;
- (void)setLineBreakMode:(long long)v;
- (void)setBaseWritingDirection:(long long)v;
- (void)setLineHeightMultiple:(double)v;
- (void)setParagraphSpacingBefore:(double)v;
- (void)setHyphenationFactor:(float)v;
- (void)setDefaultTabInterval:(double)v;
- (void)setTabStops:(NSArray *)v;
- (void)setAllowsDefaultTighteningForTruncation:(BOOL)v;
- (void)setTighteningFactorForTruncation:(double)v;
- (void)setLineBreakStrategy:(long long)v;
- (void)setUsesDefaultHyphenation:(BOOL)v;
- (void)setHeaderLevel:(long long)v;
- (void)setTextLists:(NSArray *)v;
- (void)setTextBlocks:(NSArray *)v;
- (void)setAllowsHangingPunctuation:(BOOL)v;
- (void)setListIntentOrdinal:(long long)v;
- (void)setCodeBlockIntentLanguageHint:(NSString *)v;
@end

@implementation NSParagraphStyle

+ (BOOL)supportsSecureCoding { return YES; }

+ (NSParagraphStyle *)defaultParagraphStyle
{
    static NSParagraphStyle *shared;
    if (shared == nil) shared = [[NSParagraphStyle alloc] init];
    return shared;
}

- (instancetype)init
{
    self = [super init];
    if (self) {
        _alignment = 0;
        _lineBreakMode = 0;
        _baseWritingDirection = -1;
        _tabStops = @[];
        _textLists = @[];
        _textBlocks = @[];
        _codeBlockLanguageHint = @"";
        _listIntentOrdinal = 0;
    }
    return self;
}

- (void)_copyStateTo:(NSParagraphStyle *)other
{
    other->_lineSpacing = _lineSpacing;
    other->_paragraphSpacing = _paragraphSpacing;
    other->_headIndent = _headIndent;
    other->_tailIndent = _tailIndent;
    other->_firstLineHeadIndent = _firstLineHeadIndent;
    other->_minimumLineHeight = _minimumLineHeight;
    other->_maximumLineHeight = _maximumLineHeight;
    other->_lineHeightMultiple = _lineHeightMultiple;
    other->_paragraphSpacingBefore = _paragraphSpacingBefore;
    other->_defaultTabInterval = _defaultTabInterval;
    other->_tighteningFactor = _tighteningFactor;
    other->_alignment = _alignment;
    other->_lineBreakMode = _lineBreakMode;
    other->_baseWritingDirection = _baseWritingDirection;
    other->_headerLevel = _headerLevel;
    other->_lineBreakStrategy = _lineBreakStrategy;
    other->_hyphenationFactor = _hyphenationFactor;
    other->_allowsDefaultTightening = _allowsDefaultTightening;
    other->_usesDefaultHyphenation = _usesDefaultHyphenation;
    other->_allowsHangingPunctuation = _allowsHangingPunctuation;
    other->_tabStops = _tabStops;
    other->_textLists = _textLists;
    other->_textBlocks = _textBlocks;
    other->_codeBlockLanguageHint = _codeBlockLanguageHint;
    other->_listIntentOrdinal = _listIntentOrdinal;
}

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    if ([self class] == [NSParagraphStyle class]) return self;
    NSParagraphStyle *copy = [[NSParagraphStyle alloc] init];
    [self _copyStateTo:copy];
    return copy;
}

- (id)mutableCopyWithZone:(NSZone *)zone
{
    (void)zone;
    NSMutableParagraphStyle *copy = [[NSMutableParagraphStyle alloc] init];
    [self _copyStateTo:copy];
    return copy;
}

- (BOOL)isEqual:(id)object
{
    if (self == object) return YES;
    if (![object isKindOfClass:[NSParagraphStyle class]]) return NO;
    NSParagraphStyle *o = object;
    return _lineSpacing == o->_lineSpacing &&
        _paragraphSpacing == o->_paragraphSpacing &&
        _headIndent == o->_headIndent && _tailIndent == o->_tailIndent &&
        _firstLineHeadIndent == o->_firstLineHeadIndent &&
        _minimumLineHeight == o->_minimumLineHeight &&
        _maximumLineHeight == o->_maximumLineHeight &&
        _lineHeightMultiple == o->_lineHeightMultiple &&
        _paragraphSpacingBefore == o->_paragraphSpacingBefore &&
        _defaultTabInterval == o->_defaultTabInterval &&
        _alignment == o->_alignment &&
        _lineBreakMode == o->_lineBreakMode &&
        _baseWritingDirection == o->_baseWritingDirection &&
        _hyphenationFactor == o->_hyphenationFactor;
}

- (NSUInteger)hash
{
    return (NSUInteger)_alignment ^ ((NSUInteger)_lineBreakMode << 4) ^
        ((NSUInteger)(_lineSpacing * 16.0) << 8);
}

- (double)lineSpacing { return _lineSpacing; }
- (double)paragraphSpacing { return _paragraphSpacing; }
- (long long)alignment { return _alignment; }
- (double)headIndent { return _headIndent; }
- (double)tailIndent { return _tailIndent; }
- (double)firstLineHeadIndent { return _firstLineHeadIndent; }
- (double)minimumLineHeight { return _minimumLineHeight; }
- (double)maximumLineHeight { return _maximumLineHeight; }
- (long long)lineBreakMode { return _lineBreakMode; }
- (long long)baseWritingDirection { return _baseWritingDirection; }
- (double)lineHeightMultiple { return _lineHeightMultiple; }
- (double)paragraphSpacingBefore { return _paragraphSpacingBefore; }
- (float)hyphenationFactor { return _hyphenationFactor; }
- (double)defaultTabInterval { return _defaultTabInterval; }
- (NSArray *)tabStops { return _tabStops ?: @[]; }
- (BOOL)allowsDefaultTighteningForTruncation { return _allowsDefaultTightening; }
- (double)tighteningFactorForTruncation { return _tighteningFactor; }
- (long long)lineBreakStrategy { return _lineBreakStrategy; }
- (BOOL)usesDefaultHyphenation { return _usesDefaultHyphenation; }
- (long long)headerLevel { return _headerLevel; }
- (NSArray *)textLists { return _textLists ?: @[]; }
- (NSArray *)textBlocks { return _textBlocks ?: @[]; }
- (BOOL)allowsHangingPunctuation { return _allowsHangingPunctuation; }
- (long long)listIntentOrdinal { return _listIntentOrdinal; }
- (NSString *)codeBlockIntentLanguageHint { return _codeBlockLanguageHint ?: @""; }

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeDouble:_lineSpacing forKey:@"lineSpacing"];
    [coder encodeDouble:_paragraphSpacing forKey:@"paragraphSpacing"];
    [coder encodeDouble:_headIndent forKey:@"headIndent"];
    [coder encodeDouble:_tailIndent forKey:@"tailIndent"];
    [coder encodeDouble:_firstLineHeadIndent forKey:@"firstLineHeadIndent"];
    [coder encodeInteger:_alignment forKey:@"alignment"];
    [coder encodeInteger:_lineBreakMode forKey:@"lineBreakMode"];
    [coder encodeDouble:_lineHeightMultiple forKey:@"lineHeightMultiple"];
    [coder encodeDouble:_paragraphSpacingBefore forKey:@"paragraphSpacingBefore"];
    [coder encodeFloat:_hyphenationFactor forKey:@"hyphenationFactor"];
    [coder encodeDouble:_defaultTabInterval forKey:@"defaultTabInterval"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super init];
    if (self) {
        _lineSpacing = [coder decodeDoubleForKey:@"lineSpacing"];
        _paragraphSpacing = [coder decodeDoubleForKey:@"paragraphSpacing"];
        _headIndent = [coder decodeDoubleForKey:@"headIndent"];
        _tailIndent = [coder decodeDoubleForKey:@"tailIndent"];
        _firstLineHeadIndent = [coder decodeDoubleForKey:@"firstLineHeadIndent"];
        _alignment = [coder decodeIntegerForKey:@"alignment"];
        _lineBreakMode = [coder decodeIntegerForKey:@"lineBreakMode"];
        _lineHeightMultiple = [coder decodeDoubleForKey:@"lineHeightMultiple"];
        _paragraphSpacingBefore = [coder decodeDoubleForKey:@"paragraphSpacingBefore"];
        _hyphenationFactor = [coder decodeFloatForKey:@"hyphenationFactor"];
        _defaultTabInterval = [coder decodeDoubleForKey:@"defaultTabInterval"];
        _tabStops = @[];
        _textLists = @[];
        _textBlocks = @[];
        _codeBlockLanguageHint = @"";
    }
    return self;
}

@end

@implementation NSMutableParagraphStyle
- (void)setLineSpacing:(double)v { _lineSpacing = v; }
- (void)setParagraphSpacing:(double)v { _paragraphSpacing = v; }
- (void)setAlignment:(long long)v { _alignment = v; }
- (void)setHeadIndent:(double)v { _headIndent = v; }
- (void)setTailIndent:(double)v { _tailIndent = v; }
- (void)setFirstLineHeadIndent:(double)v { _firstLineHeadIndent = v; }
- (void)setMinimumLineHeight:(double)v { _minimumLineHeight = v; }
- (void)setMaximumLineHeight:(double)v { _maximumLineHeight = v; }
- (void)setLineBreakMode:(long long)v { _lineBreakMode = v; }
- (void)setBaseWritingDirection:(long long)v { _baseWritingDirection = v; }
- (void)setLineHeightMultiple:(double)v { _lineHeightMultiple = v; }
- (void)setParagraphSpacingBefore:(double)v { _paragraphSpacingBefore = v; }
- (void)setHyphenationFactor:(float)v { _hyphenationFactor = v; }
- (void)setDefaultTabInterval:(double)v { _defaultTabInterval = v; }
- (void)setTabStops:(NSArray *)v { _tabStops = v ? [v copy] : @[]; }
- (void)setAllowsDefaultTighteningForTruncation:(BOOL)v { _allowsDefaultTightening = v; }
- (void)setTighteningFactorForTruncation:(double)v { _tighteningFactor = v; }
- (void)setLineBreakStrategy:(long long)v { _lineBreakStrategy = v; }
- (void)setUsesDefaultHyphenation:(BOOL)v { _usesDefaultHyphenation = v; }
- (void)setHeaderLevel:(long long)v { _headerLevel = v; }
- (void)setTextLists:(NSArray *)v { _textLists = v ? [v copy] : @[]; }
- (void)setTextBlocks:(NSArray *)v { _textBlocks = v ? [v copy] : @[]; }
- (void)setAllowsHangingPunctuation:(BOOL)v { _allowsHangingPunctuation = v; }
- (void)setListIntentOrdinal:(long long)v { _listIntentOrdinal = v; }
- (void)setCodeBlockIntentLanguageHint:(NSString *)v { _codeBlockLanguageHint = [v copy] ?: @""; }
@end

#pragma mark - NSTextStorage

@interface NSTextStorage : NSMutableAttributedString
@property (readonly, copy) NSArray *layoutManagers;
@property (readonly) NSUInteger editedMask;
@property (readonly) NSRange editedRange;
@property (readonly) NSInteger changeInLength;
@property (readonly) BOOL fixesAttributesLazily;
@property (strong) id delegate;
@property (strong) id textStorageObserver;
- (void)addLayoutManager:(id)layoutManager;
- (void)removeLayoutManager:(id)layoutManager;
- (void)edited:(NSUInteger)mask range:(NSRange)range changeInLength:(NSInteger)delta;
- (void)processEditing;
- (void)invalidateAttributesInRange:(NSRange)range;
- (void)ensureAttributesAreFixedInRange:(NSRange)range;
- (void)fixAttributesInRange:(NSRange)range;
- (void)fixFontAttributeInRange:(NSRange)range;
@end

@implementation NSTextStorage {
    NSMutableAttributedString *_contents;
    NSMutableArray *_layoutManagers;
    NSInteger _editCount;
    NSInteger _changeInLength;
    NSUInteger _editedMask;
    NSRange _editedRange;
}

- (instancetype)init
{
    self = [super init];
    if (self) {
        _contents = [[NSMutableAttributedString alloc] initWithString:@""];
        _layoutManagers = [NSMutableArray array];
        _editedRange = NSMakeRange(NSNotFound, 0);
    }
    return self;
}

- (instancetype)initWithString:(NSString *)string
{
    self = [super init];
    if (self) {
        _contents = [[NSMutableAttributedString alloc] initWithString:string ?: @""];
        _layoutManagers = [NSMutableArray array];
        _editedRange = NSMakeRange(NSNotFound, 0);
    }
    return self;
}

- (instancetype)initWithString:(NSString *)string attributes:(NSDictionary *)attributes
{
    self = [super init];
    if (self) {
        _contents = [[NSMutableAttributedString alloc] initWithString:string ?: @"" attributes:attributes];
        _layoutManagers = [NSMutableArray array];
        _editedRange = NSMakeRange(NSNotFound, 0);
    }
    return self;
}

- (instancetype)initWithAttributedString:(NSAttributedString *)other
{
    self = [super init];
    if (self) {
        _contents = other ? [[NSMutableAttributedString alloc] initWithAttributedString:other]
                          : [[NSMutableAttributedString alloc] initWithString:@""];
        _layoutManagers = [NSMutableArray array];
        _editedRange = NSMakeRange(NSNotFound, 0);
    }
    return self;
}

// Primitives delegate to our own mutable attributed string. PureDarwin's
// Foundation deliberately supports subclasses like NSTextStorage this way.
- (NSString *)string { return [_contents string]; }
- (NSUInteger)length { return [_contents length]; }
- (NSDictionary *)attributesAtIndex:(NSUInteger)index effectiveRange:(NSRangePointer)range
{
    return [_contents attributesAtIndex:index effectiveRange:range];
}
- (NSDictionary *)attributesAtIndex:(NSUInteger)index longestEffectiveRange:(NSRangePointer)range inRange:(NSRange)limit
{
    return [_contents attributesAtIndex:index longestEffectiveRange:range inRange:limit];
}
- (id)attribute:(NSString *)name atIndex:(NSUInteger)index effectiveRange:(NSRangePointer)range
{
    return [_contents attribute:name atIndex:index effectiveRange:range];
}
- (id)attribute:(NSString *)name atIndex:(NSUInteger)index longestEffectiveRange:(NSRangePointer)range inRange:(NSRange)limit
{
    return [_contents attribute:name atIndex:index longestEffectiveRange:range inRange:limit];
}
- (NSAttributedString *)attributedSubstringFromRange:(NSRange)range
{
    return [_contents attributedSubstringFromRange:range];
}
- (BOOL)isEqualToAttributedString:(NSAttributedString *)other
{
    return [_contents isEqualToAttributedString:other];
}
- (NSMutableString *)mutableString { return [_contents mutableString]; }

- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)string
{
    [_contents replaceCharactersInRange:range withString:string ?: @""];
    [self edited:NSTextStorageEditedCharacters range:range
        changeInLength:(NSInteger)(string ? string.length : 0) - (NSInteger)range.length];
}
- (void)replaceCharactersInRange:(NSRange)range withAttributedString:(NSAttributedString *)string
{
    [_contents replaceCharactersInRange:range withAttributedString:string];
    [self edited:NSTextStorageEditedCharacters | NSTextStorageEditedAttributes range:range
        changeInLength:(NSInteger)string.length - (NSInteger)range.length];
}
- (void)setAttributes:(NSDictionary *)attributes range:(NSRange)range
{
    [_contents setAttributes:attributes range:range];
    [self edited:NSTextStorageEditedAttributes range:range changeInLength:0];
}
- (void)addAttribute:(NSString *)name value:(id)value range:(NSRange)range
{
    [_contents addAttribute:name value:value range:range];
    [self edited:NSTextStorageEditedAttributes range:range changeInLength:0];
}
- (void)addAttributes:(NSDictionary *)attributes range:(NSRange)range
{
    [_contents addAttributes:attributes range:range];
    [self edited:NSTextStorageEditedAttributes range:range changeInLength:0];
}
- (void)removeAttribute:(NSString *)name range:(NSRange)range
{
    [_contents removeAttribute:name range:range];
    [self edited:NSTextStorageEditedAttributes range:range changeInLength:0];
}

- (NSArray *)layoutManagers { return [_layoutManagers copy]; }
- (NSUInteger)editedMask { return _editedMask; }
- (NSRange)editedRange { return _editedRange; }
- (NSInteger)changeInLength { return _changeInLength; }
- (BOOL)fixesAttributesLazily { return YES; }

- (void)addLayoutManager:(id)layoutManager
{
    if (layoutManager == nil) return;
    [_layoutManagers addObject:layoutManager];
    if ([layoutManager respondsToSelector:@selector(setTextStorage:)])
        ((void (*)(id, SEL, id))objc_msgSend)(layoutManager, @selector(setTextStorage:), self);
}
- (void)removeLayoutManager:(id)layoutManager
{
    if (layoutManager == nil) return;
    [_layoutManagers removeObjectIdenticalTo:layoutManager];
    if ([layoutManager respondsToSelector:@selector(setTextStorage:)])
        ((void (*)(id, SEL, id))objc_msgSend)(layoutManager, @selector(setTextStorage:), nil);
}

- (void)beginEditing { _editCount++; }
- (void)endEditing
{
    if (_editCount <= 0) return;
    if (--_editCount == 0) [self processEditing];
}

- (void)edited:(NSUInteger)mask range:(NSRange)range changeInLength:(NSInteger)delta
{
    _editedMask |= mask;
    if (_editedRange.location == NSNotFound) {
        _editedRange = NSMakeRange(range.location, range.length + delta);
        _changeInLength = delta;
    } else {
        NSUInteger start = MIN(_editedRange.location, range.location);
        NSUInteger end = MAX(NSMaxRange(_editedRange), NSMaxRange(range)) + delta;
        _editedRange = NSMakeRange(start, end > start ? end - start : 0);
        _changeInLength += delta;
    }
    if (_editCount == 0) [self processEditing];
}

- (void)processEditing
{
    _editedMask = 0;
    _changeInLength = 0;
    _editedRange = NSMakeRange(NSNotFound, 0);
}

- (void)invalidateAttributesInRange:(NSRange)range { (void)range; }
- (void)ensureAttributesAreFixedInRange:(NSRange)range { (void)range; }
- (void)fixAttributesInRange:(NSRange)range { (void)range; }
- (void)fixFontAttributeInRange:(NSRange)range { (void)range; }

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[NSMutableAttributedString alloc] initWithAttributedString:_contents];
}

- (id)mutableCopyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[NSMutableAttributedString alloc] initWithAttributedString:_contents];
}

@end

#pragma mark - NSTextAttachment

@interface NSTextAttachment : NSObject <NSCopying>
@property (copy) NSData *contents;
@property (copy) NSString *fileType;
@property (strong) id image;
@property (strong) id fileWrapper;
@property (strong) id attachmentCell;
@property CGRect bounds;
@property double lineLayoutPadding;
@property BOOL allowsTextAttachmentView;
- (instancetype)initWithData:(NSData *)contentData ofType:(NSString *)uti;
@end

@implementation NSTextAttachment
- (instancetype)init
{
    self = [super init];
    if (self) {
        _bounds = CGRectZero;
        _allowsTextAttachmentView = YES;
    }
    return self;
}
- (instancetype)initWithData:(NSData *)contentData ofType:(NSString *)uti
{
    self = [self init];
    if (self) {
        _contents = [contentData copy];
        _fileType = [uti copy];
    }
    return self;
}
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSTextAttachment *copy = [[NSTextAttachment alloc] initWithData:_contents ofType:_fileType];
    copy.image = _image;
    copy.fileWrapper = _fileWrapper;
    copy.attachmentCell = _attachmentCell;
    copy.bounds = _bounds;
    copy.lineLayoutPadding = _lineLayoutPadding;
    copy.allowsTextAttachmentView = _allowsTextAttachmentView;
    return copy;
}
@end
