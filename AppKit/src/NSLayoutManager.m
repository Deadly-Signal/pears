// SPDX-License-Identifier: MIT
#import <AppKit/NSLayoutManager.h>
#import <AppKit/NSTextContainer.h>
#import <AppKit/NSTextStorage.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreText/CoreText.h>
#import <objc/runtime.h>

@interface PearsTextLine : NSObject
@property NSRange range;
@property NSRect rect;
@property NSRect used;
@property (strong) id line;
@property (strong) NSTextContainer *container;
@property (strong) NSArray<NSNumber *> *offsets;
@end
@implementation PearsTextLine @end

// TODO: Replace the UTF-16-unit glyph façade with cluster-aware shaping so
// ligatures, combining sequences, bidi runs, and supplementary characters map
// to their native glyph counts while retaining CoreText line metrics.
@interface NSLayoutManager ()
@property (strong) NSMutableArray<PearsTextLine *> *pearLines;
@property (strong) NSMutableDictionary<NSNumber *, NSDictionary *> *pearTemporary;
@property (strong) NSMutableArray<NSNumber *> *pearCharacterMap;
@property BOOL pearBuilding;
@end

static const void *PearsLayoutStateKey = &PearsLayoutStateKey;

static NSRange PearsClampRange(NSRange range, NSUInteger length)
{
    NSUInteger start = MIN(range.location, length);
    NSUInteger available = length - start;
    NSUInteger count = range.length == NSUIntegerMax ? available : MIN(range.length, available);
    return NSMakeRange(start, count);
}

@implementation NSLayoutManager
- (instancetype)init
{
    self = [super init];
    if (self) {
        _textContainers = [NSMutableArray array];
        _layoutInvalid = YES;
        objc_setAssociatedObject(self, PearsLayoutStateKey, [NSMutableDictionary dictionary],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        self.pearLines = [NSMutableArray array];
        self.pearTemporary = [NSMutableDictionary dictionary];
        self.pearCharacterMap = [NSMutableArray array];
    }
    return self;
}
- (NSDictionary *)pearState { return objc_getAssociatedObject(self, PearsLayoutStateKey); }
- (NSTextStorage *)textStorage { return _textStorage; }
- (NSGlyphGenerator *)glyphGenerator { return _glyphGenerator; }
- (NSTypesetter *)typesetter { return _typesetter; }
- (id)delegate { return _delegate; }
- (NSArray *)textContainers { return [_textContainers copy]; }
- (NSTextView *)firstTextView { return ((NSTextContainer *)_textContainers.firstObject).textView; }
- (NSTextView *)textViewForBeginningOfSelection { return self.firstTextView; }
- (BOOL)layoutManagerOwnsFirstResponderInWindow:(NSWindow *)window { (void)window; return NO; }
- (void)setTextStorage:(NSTextStorage *)storage
{
    if (_textStorage == storage)
        return;
    NSTextStorage *old = _textStorage;
    _textStorage = nil;
    if (old && [old respondsToSelector:@selector(removeLayoutManager:)])
        [old removeLayoutManager:self];
    _textStorage = storage;
    if (storage && [storage respondsToSelector:@selector(addLayoutManager:)])
        [storage addLayoutManager:self];
    NSRange ignoredRange = NSMakeRange(0, 0);
    [self invalidateLayoutForCharacterRange:NSMakeRange(0, NSUIntegerMax)
                                     isSoft:NO actualCharacterRange:&ignoredRange];
}
- (void)replaceTextStorage:(NSTextStorage *)storage { [self setTextStorage:storage]; }
- (void)setGlyphGenerator:(NSGlyphGenerator *)generator { _glyphGenerator = generator; }
- (void)setTypesetter:(NSTypesetter *)typesetter { _typesetter = typesetter; }
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (BOOL)usesScreenFonts { return NO; }
- (void)setUsesScreenFonts:(BOOL)value { (void)value; }
- (void)addTextContainer:(NSTextContainer *)container { [self insertTextContainer:container atIndex:_textContainers.count]; }
- (void)insertTextContainer:(NSTextContainer *)container atIndex:(NSUInteger)index
{
    if (!container || [_textContainers containsObject:container])
        return;
    index = MIN(index, _textContainers.count);
    [_textContainers insertObject:container atIndex:index];
    container.layoutManager = self;
    _layoutInvalid = YES;
}
- (void)removeTextContainerAtIndex:(NSUInteger)index
{
    if (index >= _textContainers.count)
        return;
    NSTextContainer *container = _textContainers[index];
    if (container.layoutManager == self)
        container.layoutManager = nil;
    [_textContainers removeObjectAtIndex:index];
    _layoutInvalid = YES;
}
- (NSUInteger)numberOfGlyphs { [self ensureLayoutForTextContainer:_textContainers.firstObject]; return self.pearCharacterMap.count; }
- (NSUInteger)getGlyphs:(NSGlyph *)glyphs range:(NSRange)range
{
    NSUInteger count = self.numberOfGlyphs;
    if (range.location >= count)
        return 0;
    NSUInteger length = MIN(range.length, count - range.location);
    for (NSUInteger i = 0; glyphs && i < length; i++)
        glyphs[i] = (NSGlyph)self.pearCharacterMap[range.location + i].unsignedIntegerValue;
    return length;
}
- (NSUInteger)getGlyphsInRange:(NSRange)range glyphs:(NSGlyph *)glyphs characterIndexes:(NSUInteger *)indexes glyphInscriptions:(NSGlyphInscription *)inscriptions elasticBits:(BOOL *)elastic
{ unsigned char ignoredLevel = 0; return [self getGlyphsInRange:range glyphs:glyphs characterIndexes:indexes glyphInscriptions:inscriptions elasticBits:elastic bidiLevels:&ignoredLevel]; }
- (NSUInteger)getGlyphsInRange:(NSRange)range glyphs:(NSGlyph *)glyphs characterIndexes:(NSUInteger *)indexes glyphInscriptions:(NSGlyphInscription *)inscriptions elasticBits:(BOOL *)elastic bidiLevels:(unsigned char *)levels
{
    NSUInteger n = [self getGlyphs:glyphs range:range];
    for (NSUInteger i = 0; i < n; i++) {
        if (indexes) indexes[i] = range.location + i;
        if (inscriptions) inscriptions[i] = NSGlyphInscribeBase;
        if (elastic) elastic[i] = NO;
        if (levels) levels[i] = 0;
    }
    return n;
}
- (void)insertGlyph:(NSGlyph)glyph atGlyphIndex:(NSUInteger)index characterIndex:(NSUInteger)characterIndex
{ (void)glyph; (void)index; (void)characterIndex; NSRange ignored=NSMakeRange(0,0); [self invalidateLayoutForCharacterRange:NSMakeRange(0, NSUIntegerMax) isSoft:NO actualCharacterRange:&ignored]; }
- (void)replaceGlyphAtIndex:(NSUInteger)index withGlyph:(NSGlyph)glyph { (void)index; (void)glyph; }
- (void)deleteGlyphsInRange:(NSRange)range { (void)range; NSRange ignored=NSMakeRange(0,0); [self invalidateLayoutForCharacterRange:NSMakeRange(0, NSUIntegerMax) isSoft:NO actualCharacterRange:&ignored]; }
- (void)setCharacterIndex:(NSUInteger)characterIndex forGlyphAtIndex:(NSUInteger)glyphIndex { (void)characterIndex; (void)glyphIndex; }
- (void)setNotShownAttribute:(BOOL)value forGlyphAtIndex:(NSUInteger)index { (void)value; (void)index; }
- (void)setAttachmentSize:(NSSize)size forGlyphRange:(NSRange)range { (void)size; [self invalidateDisplayForGlyphRange:range]; }
- (void)setDrawsOutsideLineFragment:(BOOL)value forGlyphAtIndex:(NSUInteger)index { (void)value; (void)index; }

- (void)ensureLayoutForTextContainer:(NSTextContainer *)requested
{
    if (self.pearBuilding || !_layoutInvalid || !_textStorage)
        return;
    self.pearBuilding = YES;
    [self.pearLines removeAllObjects];
    [self.pearCharacterMap removeAllObjects];
    NSString *string = _textStorage.string ?: @"";
    NSUInteger length = string.length;
    for (NSUInteger i = 0; i < length; i++)
        [self.pearCharacterMap addObject:@([string characterAtIndex:i])];
    NSArray *containers = _textContainers.count ? [_textContainers copy] : (requested ? @[requested] : @[]);
    CGFloat y = 0.0;
    NSUInteger start = 0;
    NSUInteger containerIndex = 0;
    while (start < length && containers.count) {
        NSTextContainer *container = containers[MIN(containerIndex, containers.count - 1)];
        CGFloat available = container.containerSize.width;
        if (available <= 0.0) available = 1000000.0;
        available = MAX(1.0, available - 2.0 * container.lineFragmentPadding);
        NSAttributedString *attributed = [_textStorage attributedSubstringFromRange:NSMakeRange(start, length - start)];
        CTTypesetterRef typesetter = CTTypesetterCreateWithAttributedString((__bridge CFAttributedStringRef)attributed);
        CFIndex localCount = (CFIndex)(length - start);
        CFIndex breaks = CTTypesetterSuggestLineBreak(typesetter, 0, available);
        if (breaks <= 0) breaks = 1;
        breaks = MIN(breaks, localCount);
        NSString *remaining = [string substringFromIndex:start];
        NSRange newline = [remaining rangeOfString:@"\n"];
        if (newline.location != NSNotFound && newline.location < (NSUInteger)breaks)
            breaks = (CFIndex)newline.location + 1;
        CTLineRef line = CTTypesetterCreateLine(typesetter, CFRangeMake(0, breaks));
        CGFloat ascent = 0.0, descent = 0.0, leading = 0.0;
        double width = CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
        CGFloat height = MAX(1.0, ascent + descent + leading);
        PearsTextLine *record = [PearsTextLine new];
        record.range = NSMakeRange(start, (NSUInteger)breaks);
        record.container = container;
        record.rect = NSMakeRect(container.lineFragmentPadding, y, available, height);
        record.used = NSMakeRect(container.lineFragmentPadding, y, width, height);
        record.line = CFBridgingRelease(line);
        NSMutableArray *offsets = [NSMutableArray arrayWithCapacity:(NSUInteger)breaks + 1];
        for (CFIndex j = 0; j <= breaks; j++)
            [offsets addObject:@(CTLineGetOffsetForStringIndex((CTLineRef)(__bridge CFTypeRef)record.line, j, NULL))];
        record.offsets = offsets;
        [self.pearLines addObject:record];
        y += height;
        start += (NSUInteger)breaks;
        CFRelease(typesetter);
    }
    _layoutInvalid = NO;
    self.pearBuilding = NO;
    if (_delegate && [_delegate respondsToSelector:@selector(layoutManager:didCompleteLayoutForTextContainer:atEnd:)])
        [_delegate layoutManager:self didCompleteLayoutForTextContainer:self.pearLines.lastObject.container atEnd:YES];
}

- (PearsTextLine *)pearLineAtGlyph:(NSUInteger)index
{
    for (PearsTextLine *line in self.pearLines)
        if (index >= line.range.location && index < NSMaxRange(line.range)) return line;
    return self.pearLines.lastObject;
}
- (NSTextContainer *)textContainerForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRangePointer)r
{ [self ensureLayoutForTextContainer:_textContainers.firstObject]; PearsTextLine *l = [self pearLineAtGlyph:i]; if (r) *r = l ? l.range : NSMakeRange(0, 0); return l.container; }
- (NSRect)lineFragmentRectForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRangePointer)r
{ [self ensureLayoutForTextContainer:_textContainers.firstObject]; PearsTextLine *l = [self pearLineAtGlyph:i]; if (r) *r = l ? l.range : NSMakeRange(0,0); return l ? l.rect : NSZeroRect; }
- (NSRect)lineFragmentUsedRectForGlyphAtIndex:(NSUInteger)i effectiveRange:(NSRangePointer)r
{ [self ensureLayoutForTextContainer:_textContainers.firstObject]; PearsTextLine *l = [self pearLineAtGlyph:i]; if (r) *r = l ? l.range : NSMakeRange(0,0); return l ? l.used : NSZeroRect; }
- (NSPoint)locationForGlyphAtIndex:(NSUInteger)i
{ PearsTextLine *l = [self pearLineAtGlyph:i]; if (!l) return NSZeroPoint; NSUInteger j = MIN(i - l.range.location, l.offsets.count - 1); return NSMakePoint(l.rect.origin.x + l.offsets[j].doubleValue, l.rect.origin.y); }
- (NSRect)usedRectForTextContainer:(NSTextContainer *)container
{ [self ensureLayoutForTextContainer:container]; NSRect result = NSZeroRect; for (PearsTextLine *l in self.pearLines) if (l.container == container) result = NSUnionRect(result, l.used); return result; }
- (NSRect)extraLineFragmentRect { return _extraLineFragmentRect; }
- (NSRect)extraLineFragmentUsedRect { return _extraLineFragmentUsedRect; }
- (NSTextContainer *)extraLineFragmentTextContainer { return _extraLineFragmentTextContainer; }
- (void)setTextContainer:(NSTextContainer *)container forGlyphRange:(NSRange)range { (void)container; NSRange ignored=NSMakeRange(0,0); [self invalidateLayoutForCharacterRange:range isSoft:NO actualCharacterRange:&ignored]; }
- (void)setLineFragmentRect:(NSRect)rect forGlyphRange:(NSRange)range usedRect:(NSRect)used { (void)rect; (void)range; (void)used; }
- (void)setLocation:(NSPoint)point forStartOfGlyphRange:(NSRange)range { (void)point; (void)range; }
- (void)setExtraLineFragmentRect:(NSRect)rect usedRect:(NSRect)used textContainer:(NSTextContainer *)container { _extraLineFragmentRect=rect; _extraLineFragmentUsedRect=used; _extraLineFragmentTextContainer=container; }
- (void)invalidateGlyphsForCharacterRange:(NSRange)range changeInLength:(NSInteger)delta actualCharacterRange:(NSRangePointer)actual { (void)delta; if (actual) *actual = range; [self invalidateLayoutForCharacterRange:range isSoft:NO actualCharacterRange:actual]; }
- (void)invalidateLayoutForCharacterRange:(NSRange)range isSoft:(BOOL)soft actualCharacterRange:(NSRangePointer)actual { (void)soft; NSRange safe=PearsClampRange(range,_textStorage.length); if (actual) *actual=safe; _layoutInvalid=YES; }
- (void)invalidateDisplayForGlyphRange:(NSRange)range { (void)range; }
- (void)invalidateDisplayForCharacterRange:(NSRange)range { (void)range; }
- (void)textStorage:(NSTextStorage *)storage edited:(NSUInteger)mask range:(NSRange)range changeInLength:(NSInteger)delta invalidatedRange:(NSRange)invalidated { (void)storage; (void)mask; (void)delta; (void)invalidated; NSRange ignored=NSMakeRange(0,0); [self invalidateLayoutForCharacterRange:range isSoft:NO actualCharacterRange:&ignored]; }
- (void)textContainerChangedGeometry:(NSTextContainer *)container { (void)container; _layoutInvalid=YES; }
- (NSUInteger)glyphIndexForPoint:(NSPoint)p inTextContainer:(NSTextContainer *)c fractionOfDistanceThroughGlyph:(CGFloat *)fraction
{ [self ensureLayoutForTextContainer:c]; NSUInteger best=0; CGFloat distance=CGFLOAT_MAX; CGFloat part=0; for (PearsTextLine *l in self.pearLines) if (!c || l.container==c) for (NSUInteger j=0;j<l.range.length;j++) { CGFloat x=l.rect.origin.x+l.offsets[j].doubleValue; CGFloat w=l.offsets[j+1].doubleValue-l.offsets[j].doubleValue; CGFloat d=fabs(p.y-(l.rect.origin.y+l.rect.size.height/2))+fabs(p.x-(x+w/2)); if(d<distance){distance=d;best=l.range.location+j;part=w>0?(p.x-x)/w:0;} } if(fraction)*fraction=MIN(1.0,MAX(0.0,part)); return best; }
- (NSUInteger)glyphIndexForPoint:(NSPoint)p inTextContainer:(NSTextContainer *)c { CGFloat ignored=0.0; return [self glyphIndexForPoint:p inTextContainer:c fractionOfDistanceThroughGlyph:&ignored]; }
- (CGFloat)fractionOfDistanceThroughGlyphForPoint:(NSPoint)p inTextContainer:(NSTextContainer *)c { CGFloat f=0; [self glyphIndexForPoint:p inTextContainer:c fractionOfDistanceThroughGlyph:&f]; return f; }
- (NSRange)glyphRangeForTextContainer:(NSTextContainer *)c { [self ensureLayoutForTextContainer:c]; NSUInteger a=NSUIntegerMax,b=0; for(PearsTextLine*l in self.pearLines)if(l.container==c){a=MIN(a,l.range.location);b=MAX(b,NSMaxRange(l.range));} return a==NSUIntegerMax?NSMakeRange(0,0):NSMakeRange(a,b-a); }
- (NSRange)glyphRangeForCharacterRange:(NSRange)r actualCharacterRange:(NSRangePointer)a { NSUInteger n=self.numberOfGlyphs; r.location=MIN(r.location,n); r.length=MIN(r.length,n-r.location);if(a)*a=r;return r; }
- (NSRange)glyphRangeForBoundingRect:(NSRect)b inTextContainer:(NSTextContainer *)c { return [self glyphRangeForBoundingRectWithoutAdditionalLayout:b inTextContainer:c]; }
- (NSRange)glyphRangeForBoundingRectWithoutAdditionalLayout:(NSRect)b inTextContainer:(NSTextContainer *)c { [self ensureLayoutForTextContainer:c]; NSUInteger first=NSUIntegerMax,last=0;for(PearsTextLine*l in self.pearLines)if((!c||l.container==c)&&NSIntersectsRect(l.rect,b)){first=MIN(first,l.range.location);last=MAX(last,NSMaxRange(l.range));}return first==NSUIntegerMax?NSMakeRange(0,0):NSMakeRange(first,last-first); }
- (NSRange)rangeOfNominallySpacedGlyphsContainingIndex:(NSUInteger)i { return NSMakeRange(i, i<self.numberOfGlyphs?1:0); }
- (NSRect)boundingRectForGlyphRange:(NSRange)range inTextContainer:(NSTextContainer *)c { [self ensureLayoutForTextContainer:c]; NSRect out=NSZeroRect;NSUInteger end=MIN(NSMaxRange(range),self.numberOfGlyphs);for(NSUInteger i=range.location;i<end;i++){PearsTextLine*l=[self pearLineAtGlyph:i];if(l&&(!c||l.container==c)){NSUInteger j=i-l.range.location;CGFloat x=l.rect.origin.x+l.offsets[j].doubleValue;CGFloat w=l.offsets[j+1].doubleValue-l.offsets[j].doubleValue;out=NSUnionRect(out,NSMakeRect(x,l.rect.origin.y,w,l.rect.size.height));}}return out; }
- (NSRect *)rectArrayForGlyphRange:(NSRange)range withinSelectedGlyphRange:(NSRange)selected inTextContainer:(NSTextContainer *)c rectCount:(NSUInteger *)count { (void)selected; if(count)*count=0; NSRect *rect=calloc(1,sizeof(NSRect)); if(rect){rect[0]=[self boundingRectForGlyphRange:range inTextContainer:c];if(count)*count=1;}return rect; }
- (NSUInteger)characterIndexForGlyphAtIndex:(NSUInteger)i { return MIN(i,self.numberOfGlyphs); }
- (NSRange)characterRangeForGlyphRange:(NSRange)r actualGlyphRange:(NSRange *)actual { if(actual)*actual=r;return r; }
- (NSRect *)rectArrayForCharacterRange:(NSRange)r withinSelectedCharacterRange:(NSRange)s inTextContainer:(NSTextContainer *)c rectCount:(NSUInteger *)n { return [self rectArrayForGlyphRange:r withinSelectedGlyphRange:s inTextContainer:c rectCount:n]; }
- (NSUInteger)firstUnlaidGlyphIndex { return self.numberOfGlyphs; }
- (NSUInteger)firstUnlaidCharacterIndex { return self.numberOfGlyphs; }
- (void)getFirstUnlaidCharacterIndex:(NSUInteger *)c glyphIndex:(NSUInteger *)g { if(c)*c=self.firstUnlaidCharacterIndex;if(g)*g=self.firstUnlaidGlyphIndex; }
- (void)showPackedGlyphs:(char *)g length:(NSUInteger)n glyphRange:(NSRange)r atPoint:(NSPoint)p font:(NSFont *)f color:(NSColor *)c printingAdjustment:(NSSize)a { (void)g;(void)n;(void)r;(void)p;(void)f;(void)c;(void)a; }
- (void)drawBackgroundForGlyphRange:(NSRange)r atPoint:(NSPoint)p { (void)r;(void)p; }
- (void)drawGlyphsForGlyphRange:(NSRange)range atPoint:(NSPoint)origin
{
    [self ensureLayoutForTextContainer:_textContainers.firstObject];
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (!context || !_textStorage) return;
    NSUInteger end=MIN(NSMaxRange(range),_textStorage.length);
    for(NSUInteger i=range.location;i<end;i++) {
        PearsTextLine *record=[self pearLineAtGlyph:i]; if(!record)continue;
        CGFloat x=record.rect.origin.x+record.offsets[i-record.range.location].doubleValue+origin.x;
        CGFloat y=record.rect.origin.y+origin.y+record.rect.size.height;
        NSRange effective=NSMakeRange(0,0);
        id fontValue=[_textStorage attribute:(__bridge NSString *)kCTFontAttributeName atIndex:i effectiveRange:&effective];
        CTFontRef font=fontValue && CFGetTypeID((__bridge CFTypeRef)fontValue)==CTFontGetTypeID()?(__bridge CTFontRef)fontValue:CTFontCreateUIFontForLanguage(kCTFontUIFontSystem,13.0,NULL);
        UniChar ch=[_textStorage.string characterAtIndex:i]; CGGlyph glyph=0;
        if(CTFontGetGlyphsForCharacters(font,&ch,&glyph,1)) { CGPoint pos=CGPointMake(x,y); CTFontDrawGlyphs(font,&glyph,&pos,1,context); }
        if(!fontValue)CFRelease(font);
    }
}
// TODO: Render text decoration and temporary drawing attributes when the
// graphics backend exposes the full NSColor/NSParagraphStyle contract.
- (void)drawUnderlineForGlyphRange:(NSRange)r underlineType:(NSInteger)t baselineOffset:(CGFloat)b lineFragmentRect:(NSRect)l lineFragmentGlyphRange:(NSRange)g containerOrigin:(NSPoint)o { (void)r;(void)t;(void)b;(void)l;(void)g;(void)o; }
- (void)underlineGlyphRange:(NSRange)r underlineType:(NSInteger)t lineFragmentRect:(NSRect)l lineFragmentGlyphRange:(NSRange)g containerOrigin:(NSPoint)o { [self drawUnderlineForGlyphRange:r underlineType:t baselineOffset:0 lineFragmentRect:l lineFragmentGlyphRange:g containerOrigin:o]; }
- (void)drawStrikethroughForGlyphRange:(NSRange)r strikethroughType:(NSInteger)t baselineOffset:(CGFloat)b lineFragmentRect:(NSRect)l lineFragmentGlyphRange:(NSRange)g containerOrigin:(NSPoint)o { (void)r;(void)t;(void)b;(void)l;(void)g;(void)o; }
- (void)strikethroughGlyphRange:(NSRange)r strikethroughType:(NSInteger)t lineFragmentRect:(NSRect)l lineFragmentGlyphRange:(NSRange)g containerOrigin:(NSPoint)o { [self drawStrikethroughForGlyphRange:r strikethroughType:t baselineOffset:0 lineFragmentRect:l lineFragmentGlyphRange:g containerOrigin:o]; }
- (CGFloat)defaultLineHeightForFont:(NSFont *)font { CGFloat size=font.pointSize>0?font.pointSize:13; CTFontRef ct=CTFontCreateUIFontForLanguage(kCTFontUIFontSystem,size,NULL); CGFloat h=CTFontGetAscent(ct)+CTFontGetDescent(ct)+CTFontGetLeading(ct);CFRelease(ct);return h; }
- (NSDictionary *)temporaryAttributesAtCharacterIndex:(NSUInteger)i effectiveRange:(NSRangePointer)r { NSDictionary*d=self.pearTemporary[@(i)]?:@{};if(r)*r=NSMakeRange(i<self.numberOfGlyphs?i:0,d.count?1:0);return d; }
- (void)setTemporaryAttributes:(NSDictionary *)d forCharacterRange:(NSRange)r { r=PearsClampRange(r,_textStorage.length); for(NSUInteger i=r.location;i<NSMaxRange(r);i++)if(d.count)self.pearTemporary[@(i)]=[d copy];else[self.pearTemporary removeObjectForKey:@(i)]; }
- (void)addTemporaryAttributes:(NSDictionary *)d forCharacterRange:(NSRange)r { r=PearsClampRange(r,_textStorage.length); for(NSUInteger i=r.location;i<NSMaxRange(r);i++){NSMutableDictionary*m=[self.pearTemporary[@(i)] mutableCopy]?:[NSMutableDictionary dictionary];[m addEntriesFromDictionary:d];self.pearTemporary[@(i)]=m;} }
- (void)removeTemporaryAttribute:(NSString *)name forCharacterRange:(NSRange)r { r=PearsClampRange(r,_textStorage.length); for(NSUInteger i=r.location;i<NSMaxRange(r);i++){NSMutableDictionary*m=[self.pearTemporary[@(i)] mutableCopy];[m removeObjectForKey:name];self.pearTemporary[@(i)]=m?:@{};} }
- (id)temporaryAttribute:(NSString *)name atCharacterIndex:(NSUInteger)i effectiveRange:(NSRangePointer)r { return [self temporaryAttributesAtCharacterIndex:i effectiveRange:r][name]; }
- (id)temporaryAttribute:(NSString *)name atCharacterIndex:(NSUInteger)i longestEffectiveRange:(NSRangePointer)r inRange:(NSRange)limit { (void)limit;return [self temporaryAttribute:name atCharacterIndex:i effectiveRange:r]; }
- (NSDictionary *)temporaryAttributesAtCharacterIndex:(NSUInteger)i longestEffectiveRange:(NSRangePointer)r inRange:(NSRange)limit { (void)limit;return [self temporaryAttributesAtCharacterIndex:i effectiveRange:r]; }
- (void)addTemporaryAttribute:(NSString *)name value:(id)value forCharacterRange:(NSRange)r { [self addTemporaryAttributes:@{name:value} forCharacterRange:r]; }
- (NSArray *)rulerMarkersForTextView:(NSTextView *)v paragraphStyle:(NSParagraphStyle *)s ruler:(NSRulerView *)r { (void)v;(void)s;(void)r;return @[]; }
- (NSView *)rulerAccessoryViewForTextView:(NSTextView *)v paragraphStyle:(NSParagraphStyle *)s ruler:(NSRulerView *)r enabled:(BOOL)e { (void)v;(void)s;(void)r;(void)e;return nil; }
@end
