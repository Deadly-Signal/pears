// SPDX-License-Identifier: MIT
#import <AppKit/NSText.h>
#import <AppKit/NSSpellChecker.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSData.h>
#import <AppKit/NSPasteboard.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTFramesetter.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGPath.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <stdlib.h>

static NSString * const NSTextStringKey = @"string";
static NSString * const NSTextAttributedStringKey = @"attributedString";
static NSString * const NSTextDelegateKey = @"delegate";
static NSString * const NSTextEditableKey = @"editable";
static NSString * const NSTextSelectableKey = @"selectable";
static NSString * const NSTextRichTextKey = @"richText";
static NSString * const NSTextImportsGraphicsKey = @"importsGraphics";
static NSString * const NSTextFieldEditorKey = @"fieldEditor";
static NSString * const NSTextUsesFontPanelKey = @"usesFontPanel";
static NSString * const NSTextDrawsBackgroundKey = @"drawsBackground";
static NSString * const NSTextBackgroundColorKey = @"backgroundColor";
static NSString * const NSTextSelectedRangeKey = @"selectedRange";
static NSString * const NSTextRulerVisibleKey = @"rulerVisible";
static NSString * const NSTextFontKey = @"font";
static NSString * const NSTextTextColorKey = @"textColor";
static NSString * const NSTextAlignmentKey = @"alignment";
static NSString * const NSTextWritingDirectionKey = @"writingDirection";
static NSString * const NSTextMaxSizeKey = @"maxSize";
static NSString * const NSTextMinSizeKey = @"minSize";
static NSString * const NSTextHorizontallyResizableKey = @"horizontallyResizable";
static NSString * const NSTextVerticallyResizableKey = @"verticallyResizable";
static NSString * const NSTextFieldEditorHostKey = @"fieldEditorHost";
static NSString * const NSTextVisibleRangeKey = @"visibleCharacterRange";
static NSString * const NSTextPasteboardType = @"public.utf8-plain-text";

static NSAttributedString *NSTextReadDocument(NSData *data, NSString *type)
{
    if (data == nil)
        return nil;
    SEL selector = sel_registerName(
        "initWithData:options:documentAttributes:error:");
    Class cls = [NSAttributedString class];
    if (![cls instancesRespondToSelector:selector])
        return nil;
    NSDictionary *options = @{ @"NSDocumentTypeDocumentAttribute": type };
    id allocated = [cls alloc];
    NSError *error = nil;
    id result = ((id (*)(id, SEL, id, id, id *, NSError **))objc_msgSend)(
        allocated, selector, data, options, NULL, &error);
    (void)error;
    return [result isKindOfClass:cls] ? result : nil;
}

static NSData *NSTextWriteDocument(NSAttributedString *text, NSRange range,
                                   NSString *type)
{
    SEL selector = sel_registerName(
        "dataFromRange:documentAttributes:error:");
    if (![text respondsToSelector:selector])
        return nil;
    NSDictionary *attributes = @{ @"NSDocumentTypeDocumentAttribute": type };
    NSError *error = nil;
    id result = ((id (*)(id, SEL, NSRange, id, NSError **))objc_msgSend)(
        text, selector, range, attributes, &error);
    (void)error;
    return [result isKindOfClass:[NSData class]] ? result : nil;
}

static BOOL NSTextValidRange(NSRange range, NSUInteger length)
{
    return range.location <= length && range.length <= length - range.location;
}

@interface NSTextWeakReference : NSObject {
@public
    __weak id value;
}
@end

@implementation NSTextWeakReference
@end

@implementation NSText

- (void)_setFieldEditorHost:(id)host
{
    NSTextWeakReference *reference = nil;
    if (host != nil) {
        reference = [[NSTextWeakReference alloc] init];
        reference->value = host;
        ((NSMutableDictionary *)_ivars)[NSTextFieldEditorHostKey] = reference;
    } else {
        [(NSMutableDictionary *)_ivars removeObjectForKey:NSTextFieldEditorHostKey];
    }
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _ivars = [[NSMutableDictionary alloc] init];
        NSMutableDictionary *state = _ivars;
        state[NSTextStringKey] = @"";
        state[NSTextEditableKey] = @NO;
        state[NSTextSelectableKey] = @YES;
        state[NSTextRichTextKey] = @YES;
        state[NSTextImportsGraphicsKey] = @NO;
        state[NSTextFieldEditorKey] = @NO;
        state[NSTextUsesFontPanelKey] = @YES;
        state[NSTextDrawsBackgroundKey] = @NO;
        state[NSTextAlignmentKey] = @0;
        state[NSTextWritingDirectionKey] = @0;
        state[NSTextSelectedRangeKey] = NSStringFromRange(NSMakeRange(0, 0));
        state[NSTextRulerVisibleKey] = @NO;
        state[NSTextMaxSizeKey] = NSStringFromSize(NSMakeSize(0.0, 0.0));
        state[NSTextMinSizeKey] = NSStringFromSize(NSMakeSize(0.0, 0.0));
        state[NSTextHorizontallyResizableKey] = @NO;
        state[NSTextVerticallyResizableKey] = @NO;
    }
    return self;
}

- (NSString *)string { return ((NSMutableDictionary *)_ivars)[NSTextStringKey] ?: @""; }
- (void)setString:(NSString *)string
{
    NSString *replacement = [string copy] ?: @"";
    ((NSMutableDictionary *)_ivars)[NSTextStringKey] = replacement;
    ((NSMutableDictionary *)_ivars)[NSTextAttributedStringKey] =
        [[NSAttributedString alloc] initWithString:replacement];
    NSRange selected = self.selectedRange;
    NSUInteger length = replacement.length;
    if (selected.location > length)
        selected = NSMakeRange(length, 0);
    else if (selected.length > length - selected.location)
        selected.length = length - selected.location;
    self.selectedRange = selected;
    [self setNeedsDisplay:YES];
}

- (NSAttributedString *)attributedString
{
    NSAttributedString *value =
        ((NSMutableDictionary *)_ivars)[NSTextAttributedStringKey];
    return value ?: [[NSAttributedString alloc] initWithString:self.string];
}

- (void)setAttributedString:(NSAttributedString *)value
{
    NSAttributedString *replacement = value != nil
        ? [value copy] : [[NSAttributedString alloc] initWithString:@""];
    if (!self.isRichText && replacement.length != 0)
        replacement = [[NSAttributedString alloc] initWithString:replacement.string];
    ((NSMutableDictionary *)_ivars)[NSTextAttributedStringKey] = replacement;
    ((NSMutableDictionary *)_ivars)[NSTextStringKey] = replacement.string ?: @"";
    NSRange selected = self.selectedRange;
    NSUInteger length = self.string.length;
    if (selected.location > length)
        selected = NSMakeRange(length, 0);
    else if (selected.length > length - selected.location)
        selected.length = length - selected.location;
    self.selectedRange = selected;
    [self setNeedsDisplay:YES];
}

- (id)delegate
{
    NSTextWeakReference *reference =
        ((NSMutableDictionary *)_ivars)[NSTextDelegateKey];
    return reference == nil ? nil : reference->value;
}
- (void)setDelegate:(id)delegate
{
    NSTextWeakReference *reference = [[NSTextWeakReference alloc] init];
    reference->value = delegate;
    ((NSMutableDictionary *)_ivars)[NSTextDelegateKey] = reference;
}

#define TEXT_BOOL_ACCESSORS(getter, setter, key) \
- (BOOL)getter { return [((NSMutableDictionary *)_ivars)[key] boolValue]; } \
- (void)setter:(BOOL)value { ((NSMutableDictionary *)_ivars)[key] = @(value); }

- (BOOL)isEditable
{
    return [((NSMutableDictionary *)_ivars)[NSTextEditableKey] boolValue];
}
- (void)setEditable:(BOOL)value
{
    NSMutableDictionary *state = _ivars;
    if (self.isEditable == value)
        return;
    state[NSTextEditableKey] = @(value);
    [self setNeedsDisplay:YES];
}
- (BOOL)isSelectable
{
    return [((NSMutableDictionary *)_ivars)[NSTextSelectableKey] boolValue];
}
- (void)setSelectable:(BOOL)value
{
    NSMutableDictionary *state = _ivars;
    if (self.isSelectable == value)
        return;
    state[NSTextSelectableKey] = @(value);
    if (!value)
        self.selectedRange = NSMakeRange(0, 0);
    [self setNeedsDisplay:YES];
}
- (BOOL)isRichText
{
    return [((NSMutableDictionary *)_ivars)[NSTextRichTextKey] boolValue];
}
- (void)setRichText:(BOOL)value
{
    if (self.isRichText == value)
        return;
    ((NSMutableDictionary *)_ivars)[NSTextRichTextKey] = @(value);
    if (!value) {
        NSAttributedString *plain =
            [[NSAttributedString alloc] initWithString:self.string];
        ((NSMutableDictionary *)_ivars)[NSTextAttributedStringKey] = plain;
    }
    [self setNeedsDisplay:YES];
}
TEXT_BOOL_ACCESSORS(importsGraphics, setImportsGraphics, NSTextImportsGraphicsKey)
TEXT_BOOL_ACCESSORS(isFieldEditor, setFieldEditor, NSTextFieldEditorKey)
TEXT_BOOL_ACCESSORS(usesFontPanel, setUsesFontPanel, NSTextUsesFontPanelKey)
TEXT_BOOL_ACCESSORS(drawsBackground, setDrawsBackground, NSTextDrawsBackgroundKey)

- (BOOL)isHorizontallyResizable
{
    return [((NSMutableDictionary *)_ivars)[NSTextHorizontallyResizableKey]
        boolValue];
}
- (void)setHorizontallyResizable:(BOOL)value
{
    NSMutableDictionary *state = _ivars;
    if (self.isHorizontallyResizable == value)
        return;
    state[NSTextHorizontallyResizableKey] = @(value);
    [self setNeedsDisplay:YES];
}
- (BOOL)isVerticallyResizable
{
    return [((NSMutableDictionary *)_ivars)[NSTextVerticallyResizableKey]
        boolValue];
}
- (void)setVerticallyResizable:(BOOL)value
{
    NSMutableDictionary *state = _ivars;
    if (self.isVerticallyResizable == value)
        return;
    state[NSTextVerticallyResizableKey] = @(value);
    [self setNeedsDisplay:YES];
}

- (NSColor *)backgroundColor { return ((NSMutableDictionary *)_ivars)[NSTextBackgroundColorKey]; }
- (void)setBackgroundColor:(NSColor *)color
{
    NSColor *oldColor = ((NSMutableDictionary *)_ivars)[NSTextBackgroundColorKey];
    if (oldColor == color || [oldColor isEqual:color])
        return;
    if (color != nil)
        ((NSMutableDictionary *)_ivars)[NSTextBackgroundColorKey] = [color copy];
    else
        [(NSMutableDictionary *)_ivars removeObjectForKey:NSTextBackgroundColorKey];
    [self setNeedsDisplay:YES];
}

- (BOOL)isRulerVisible
{
    NSView *ancestor = self.superview;
    while (ancestor != nil) {
        if ([ancestor respondsToSelector:@selector(areRulersVisible)])
            return ((BOOL (*)(id, SEL))objc_msgSend)(
                ancestor, sel_registerName("areRulersVisible"));
        ancestor = ancestor.superview;
    }
    return [((NSMutableDictionary *)_ivars)[NSTextRulerVisibleKey] boolValue];
}

- (void)toggleRuler:(id)sender
{
    (void)sender;
    NSMutableDictionary *state = _ivars;
    BOOL visible = self.isRulerVisible;
    NSView *ancestor = self.superview;
    while (ancestor != nil) {
        if ([ancestor respondsToSelector:@selector(setRulersVisible:)]) {
            ((void (*)(id, SEL, BOOL))objc_msgSend)(
                ancestor, sel_registerName("setRulersVisible:"), !visible);
            [self setNeedsDisplay:YES];
            return;
        }
        ancestor = ancestor.superview;
    }
    state[NSTextRulerVisibleKey] = @(!visible);
    [self setNeedsDisplay:YES];
}

- (NSRange)selectedRange
{
    NSString *encoded = ((NSMutableDictionary *)_ivars)[NSTextSelectedRangeKey];
    return encoded == nil ? NSMakeRange(0, 0) : NSRangeFromString(encoded);
}
- (void)setSelectedRange:(NSRange)range
{
    NSUInteger length = self.string.length;
    if (!self.isSelectable)
        range = NSMakeRange(0, 0);
    else if (range.location > length)
        range = NSMakeRange(length, 0);
    else if (range.length > length - range.location)
        range.length = length - range.location;
    NSRange oldRange = self.selectedRange;
    if (NSEqualRanges(oldRange, range))
        return;
    ((NSMutableDictionary *)_ivars)[NSTextSelectedRangeKey] = NSStringFromRange(range);
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;
    NSRect viewBounds = self.bounds;
    NSRect bounds = viewBounds;
    NSSize inset = NSZeroSize;
    SEL insetSelector = sel_registerName("textContainerInset");
    if ([self respondsToSelector:insetSelector])
        inset = ((NSSize (*)(id, SEL))objc_msgSend)(self, insetSelector);
    bounds.origin.x += MAX(0.0, inset.width);
    bounds.origin.y += MAX(0.0, inset.height);
    bounds.size.width = MAX(0.0, bounds.size.width - 2.0 * MAX(0.0, inset.width));
    bounds.size.height = MAX(0.0, bounds.size.height - 2.0 * MAX(0.0, inset.height));
    if (self.drawsBackground) {
        NSColor *background = self.backgroundColor ?: [NSColor textBackgroundColor];
        [background setFill];
        NSRectFill(viewBounds);
    }
    NSAttributedString *content = self.attributedString;
    if (content.length == 0)
        return;
    NSMutableAttributedString *layout = [content mutableCopy];
    NSRange effectiveRange = NSMakeRange(0, 0);
    id fontValue = [layout attribute:(__bridge NSString *)kCTFontAttributeName
                             atIndex:0 effectiveRange:&effectiveRange];
    if (fontValue == nil) {
        CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
        if (font == NULL)
            return;
        [layout addAttribute:(__bridge NSString *)kCTFontAttributeName
                       value:(__bridge id)font range:NSMakeRange(0, layout.length)];
        CFRelease(font);
    }
    CTFramesetterRef framesetter = CTFramesetterCreateWithAttributedString(
        (__bridge CFAttributedStringRef)layout);
    if (framesetter == NULL)
        return;
    CGMutablePathRef path = CGPathCreateMutable();
    if (path == NULL) {
        CFRelease(framesetter);
        return;
    }
    CGPathAddRect(path, NULL, CGRectMake(bounds.origin.x, bounds.origin.y,
                                         MAX(0.0, bounds.size.width),
                                         MAX(0.0, bounds.size.height)));
    CTFrameRef frame = CTFramesetterCreateFrame(framesetter,
        CFRangeMake(0, (CFIndex)layout.length), path, NULL);
    if (frame != NULL) {
        CGContextSaveGState(context);
        CGContextClipToRect(context, bounds);
        NSRange selection = self.selectedRange;
        if (selection.length != 0) {
            CFArrayRef frameLines = CTFrameGetLines(frame);
            CFIndex lineCount = CFArrayGetCount(frameLines);
            CGPoint *origins = calloc((size_t)lineCount, sizeof(*origins));
            if (origins != NULL) {
                CTFrameGetLineOrigins(frame, CFRangeMake(0, lineCount), origins);
                for (CFIndex index = 0; index < lineCount; index++) {
                    CTLineRef line = (CTLineRef)CFArrayGetValueAtIndex(frameLines, index);
                    CFRange chars = CTLineGetStringRange(line);
                    if (chars.location < 0 || chars.length < 0)
                        continue;
                    NSUInteger start = MAX(selection.location, (NSUInteger)chars.location);
                    NSUInteger end = MIN(NSMaxRange(selection),
                        (NSUInteger)(chars.location + chars.length));
                    if (start < end) {
                        CGFloat a = CTLineGetOffsetForStringIndex(line, (CFIndex)start, NULL);
                        CGFloat b = CTLineGetOffsetForStringIndex(line, (CFIndex)end, NULL);
                        CGFloat ascent = 0.0, descent = 0.0;
                        (void)CTLineGetTypographicBounds(line, &ascent, &descent, NULL);
                        [[NSColor selectedControlColor] setFill];
                        NSRectFill(NSMakeRect(bounds.origin.x + origins[index].x + a,
                            bounds.origin.y + origins[index].y - descent,
                            MAX(1.0, b - a), ascent + descent));
                    }
                }
                free(origins);
            }
        }
        CTFrameDraw(frame, context);
        if (selection.length != 0) {
            CFArrayRef frameLines = CTFrameGetLines(frame);
            CFIndex lineCount = CFArrayGetCount(frameLines);
            CGPoint *origins = calloc((size_t)lineCount, sizeof(*origins));
            if (origins != NULL) {
                CTFrameGetLineOrigins(frame, CFRangeMake(0, lineCount), origins);
                [[NSColor selectedControlTextColor] setFill];
                for (CFIndex index = 0; index < lineCount; index++) {
                    CTLineRef line = (CTLineRef)CFArrayGetValueAtIndex(frameLines, index);
                    CFRange chars = CTLineGetStringRange(line);
                    if (chars.location < 0 || chars.length < 0)
                        continue;
                    NSUInteger start = MAX(selection.location, (NSUInteger)chars.location);
                    NSUInteger end = MIN(NSMaxRange(selection),
                        (NSUInteger)(chars.location + chars.length));
                    if (start >= end)
                        continue;
                    CGFloat a = CTLineGetOffsetForStringIndex(line, (CFIndex)start, NULL);
                    CGFloat b = CTLineGetOffsetForStringIndex(line, (CFIndex)end, NULL);
                    CGFloat ascent = 0.0, descent = 0.0;
                    (void)CTLineGetTypographicBounds(line, &ascent, &descent, NULL);
                    CGContextSaveGState(context);
                    CGContextClipToRect(context, CGRectMake(
                        bounds.origin.x + origins[index].x + a,
                        bounds.origin.y + origins[index].y - descent,
                        MAX(1.0, b - a), ascent + descent));
                    CGContextSetTextPosition(context,
                        bounds.origin.x + origins[index].x,
                        bounds.origin.y + origins[index].y);
                    CTLineDraw(line, context);
                    CGContextRestoreGState(context);
                }
                free(origins);
            }
        }
        if (self.isFieldEditor && selection.length == 0) {
            CFArrayRef frameLines = CTFrameGetLines(frame);
            CFIndex lineCount = CFArrayGetCount(frameLines);
            CGPoint *origins = calloc((size_t)lineCount, sizeof(*origins));
            if (origins != NULL) {
                CTFrameGetLineOrigins(frame, CFRangeMake(0, lineCount), origins);
                for (CFIndex index = 0; index < lineCount; index++) {
                    CTLineRef line = (CTLineRef)CFArrayGetValueAtIndex(frameLines, index);
                    CFRange chars = CTLineGetStringRange(line);
                    if (chars.location < 0 || chars.length < 0)
                        continue;
                    if (selection.location >= (NSUInteger)chars.location &&
                        selection.location <= (NSUInteger)(chars.location + chars.length)) {
                        CGFloat ascent = 0.0, descent = 0.0;
                        CGFloat x = CTLineGetOffsetForStringIndex(line,
                            (CFIndex)selection.location, NULL);
                        (void)CTLineGetTypographicBounds(line, &ascent, &descent, NULL);
                        [[NSColor textColor] setFill];
                        NSRectFill(NSMakeRect(bounds.origin.x + origins[index].x + x,
                            bounds.origin.y + origins[index].y - descent, 1.0,
                            ascent + descent));
                        break;
                    }
                }
                free(origins);
            }
        }
        CGContextRestoreGState(context);
        CFRelease(frame);
    }
    CGPathRelease(path);
    CFRelease(framesetter);
}

- (NSRect)_boundsForCharacterRange:(NSRange)range
{
    NSUInteger length = self.attributedString.length;
    if (range.location > length)
        return NSZeroRect;
    range.length = MIN(range.length, length - range.location);
    NSAttributedString *content = self.attributedString;
    if (content.length == 0)
        return NSZeroRect;
    CTFramesetterRef framesetter = CTFramesetterCreateWithAttributedString(
        (__bridge CFAttributedStringRef)content);
    if (framesetter == NULL)
        return NSZeroRect;
    CGMutablePathRef path = CGPathCreateMutable();
    if (path == NULL) {
        CFRelease(framesetter);
        return NSZeroRect;
    }
    NSRect bounds = self.bounds;
    NSSize inset = NSZeroSize;
    SEL insetSelector = sel_registerName("textContainerInset");
    if ([self respondsToSelector:insetSelector])
        inset = ((NSSize (*)(id, SEL))objc_msgSend)(self, insetSelector);
    bounds.origin.x += MAX(0.0, inset.width);
    bounds.origin.y += MAX(0.0, inset.height);
    bounds.size.width = MAX(0.0, bounds.size.width - 2.0 * MAX(0.0, inset.width));
    bounds.size.height = MAX(0.0, bounds.size.height - 2.0 * MAX(0.0, inset.height));
    CGPathAddRect(path, NULL, CGRectMake(bounds.origin.x, bounds.origin.y,
        MAX(0.0, bounds.size.width), MAX(0.0, bounds.size.height)));
    CTFrameRef frame = CTFramesetterCreateFrame(framesetter,
        CFRangeMake(0, (CFIndex)content.length), path, NULL);
    NSRect result = NSZeroRect;
    if (frame != NULL) {
        CFArrayRef lines = CTFrameGetLines(frame);
        CFIndex count = CFArrayGetCount(lines);
        CGPoint *origins = calloc((size_t)count, sizeof(*origins));
        if (origins != NULL) {
            CTFrameGetLineOrigins(frame, CFRangeMake(0, count), origins);
            NSUInteger end = NSMaxRange(range);
            for (CFIndex i = 0; i < count; i++) {
                CTLineRef line = (CTLineRef)CFArrayGetValueAtIndex(lines, i);
                CFRange chars = CTLineGetStringRange(line);
                if (chars.location < 0 || chars.length < 0)
                    continue;
                NSUInteger lineStart = (NSUInteger)chars.location;
                NSUInteger lineEnd = lineStart + (NSUInteger)chars.length;
                if (range.location <= lineEnd && end >= lineStart) {
                    CGFloat a = CTLineGetOffsetForStringIndex(line,
                        (CFIndex)MAX(range.location, lineStart), NULL);
                    CGFloat b = CTLineGetOffsetForStringIndex(line,
                        (CFIndex)MIN(end, lineEnd), NULL);
                    CGFloat ascent = 0.0, descent = 0.0;
                    (void)CTLineGetTypographicBounds(line, &ascent, &descent, NULL);
                    result = NSMakeRect(bounds.origin.x + origins[i].x + a,
                        bounds.origin.y + origins[i].y - descent,
                        MAX(1.0, b - a), ascent + descent);
                    break;
                }
            }
            free(origins);
        }
        CFRelease(frame);
    }
    CGPathRelease(path);
    CFRelease(framesetter);
    return result;
}

- (NSFont *)font { return ((NSMutableDictionary *)_ivars)[NSTextFontKey]; }
- (void)setFont:(NSFont *)font
{
    NSMutableDictionary *state = _ivars;
    NSFont *oldFont = state[NSTextFontKey];
    if (oldFont == font)
        return;
    if (font != nil)
        state[NSTextFontKey] = font;
    else
        [state removeObjectForKey:NSTextFontKey];
    [self setNeedsDisplay:YES];
}
- (void)setFont:(NSFont *)font range:(NSRange)range
{
    NSUInteger length = self.attributedString.length;
    if (range.location > length || range.length > length - range.location ||
        range.length == 0)
        return;
    NSMutableAttributedString *updated = [self.attributedString mutableCopy];
    if (font != nil)
        [updated addAttribute:@"NSFont" value:font range:range];
    else
        [updated removeAttribute:@"NSFont" range:range];
    ((NSMutableDictionary *)_ivars)[NSTextAttributedStringKey] = updated;
    [self setNeedsDisplay:YES];
}
- (NSColor *)textColor { return ((NSMutableDictionary *)_ivars)[NSTextTextColorKey]; }
- (void)setTextColor:(NSColor *)color
{
    NSColor *oldColor = ((NSMutableDictionary *)_ivars)[NSTextTextColorKey];
    if (oldColor == color || [oldColor isEqual:color])
        return;
    if (color != nil)
        ((NSMutableDictionary *)_ivars)[NSTextTextColorKey] = [color copy];
    else
        [(NSMutableDictionary *)_ivars removeObjectForKey:NSTextTextColorKey];
    [self setNeedsDisplay:YES];
}
- (void)setTextColor:(NSColor *)color range:(NSRange)range
{
    NSUInteger length = self.attributedString.length;
    if (range.location > length || range.length > length - range.location ||
        range.length == 0)
        return;
    NSMutableAttributedString *updated = [self.attributedString mutableCopy];
    if (color != nil)
        [updated addAttribute:@"NSColor" value:color range:range];
    else
        [updated removeAttribute:@"NSColor" range:range];
    ((NSMutableDictionary *)_ivars)[NSTextAttributedStringKey] = updated;
    [self setNeedsDisplay:YES];
}

- (long long)alignment { return [((NSMutableDictionary *)_ivars)[NSTextAlignmentKey] longLongValue]; }
- (void)setAlignment:(long long)value
{
    // NSTextAlignment values are left, right, center, justified, natural.
    if (value < 0 || value > 4)
        return;
    if (self.alignment == value)
        return;
    ((NSMutableDictionary *)_ivars)[NSTextAlignmentKey] = @(value);
    [self setNeedsDisplay:YES];
}
- (long long)baseWritingDirection
{
    return [((NSMutableDictionary *)_ivars)[NSTextWritingDirectionKey] longLongValue];
}
- (void)setBaseWritingDirection:(long long)value
{
    // NSWritingDirection values are natural, left-to-right, right-to-left.
    if (value < 0 || value > 2)
        return;
    if (self.baseWritingDirection == value)
        return;
    ((NSMutableDictionary *)_ivars)[NSTextWritingDirectionKey] = @(value);
    [self setNeedsDisplay:YES];
}

- (NSSize)maxSize
{
    NSString *encoded = ((NSMutableDictionary *)_ivars)[NSTextMaxSizeKey];
    return encoded == nil ? NSMakeSize(0.0, 0.0) : NSSizeFromString(encoded);
}
- (void)setMaxSize:(NSSize)value
{
    value.width = MAX(0.0, value.width);
    value.height = MAX(0.0, value.height);
    NSSize minimum = self.minSize;
    if (minimum.width > value.width)
        minimum.width = value.width;
    if (minimum.height > value.height)
        minimum.height = value.height;
    if (!NSEqualSizes(minimum, self.minSize))
        [self setMinSize:minimum];
    if (NSEqualSizes(self.maxSize, value))
        return;
    ((NSMutableDictionary *)_ivars)[NSTextMaxSizeKey] = NSStringFromSize(value);
}
- (NSSize)minSize
{
    NSString *encoded = ((NSMutableDictionary *)_ivars)[NSTextMinSizeKey];
    return encoded == nil ? NSMakeSize(0.0, 0.0) : NSSizeFromString(encoded);
}
- (void)setMinSize:(NSSize)value
{
    value.width = MAX(0.0, value.width);
    value.height = MAX(0.0, value.height);
    NSSize maximum = self.maxSize;
    if (maximum.width > 0.0 && value.width > maximum.width)
        value.width = maximum.width;
    if (maximum.height > 0.0 && value.height > maximum.height)
        value.height = maximum.height;
    if (NSEqualSizes(self.minSize, value))
        return;
    ((NSMutableDictionary *)_ivars)[NSTextMinSizeKey] = NSStringFromSize(value);
}

- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)replacement
{
    if (!self.isEditable || !self.isSelectable)
        return;
    if (replacement != nil && ![replacement isKindOfClass:[NSString class]])
        return;
    NSString *text = self.string;
    NSUInteger length = text.length;
    if (range.location > length || range.length > length - range.location)
        return;
    NSString *inserted = replacement ?: @"";
    if (self.isFieldEditor) {
        id host = ((NSMutableDictionary *)_ivars)[NSTextFieldEditorHostKey];
        SEL selector = sel_registerName(
            "textView:shouldChangeTextInRange:replacementString:");
        if (host != nil && [host respondsToSelector:selector] &&
            !((BOOL (*)(id, SEL, id, NSRange, id))objc_msgSend)(
                host, selector, self, range, inserted))
            return;
    }
    id<NSTextDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:
            @selector(textView:shouldChangeTextInRange:replacementString:)] &&
        ![delegate textView:self shouldChangeTextInRange:range
          replacementString:inserted])
        return;
    NSMutableAttributedString *updated = [self.attributedString mutableCopy];
    [updated replaceCharactersInRange:range withString:inserted];
    [self setAttributedString:updated];
    self.selectedRange = NSMakeRange(range.location + inserted.length, 0);
    [self didChangeText];
}

- (void)replaceCharactersInRange:(NSRange)range withAttributedString:(NSAttributedString *)replacement
{
    if (!self.isEditable || !self.isSelectable || replacement == nil ||
        ![replacement isKindOfClass:[NSAttributedString class]])
        return;
    NSUInteger length = self.attributedString.length;
    if (range.location > length || range.length > length - range.location)
        return;
    NSString *plain = replacement.string ?: @"";
    if (!self.isRichText)
        replacement = [[NSAttributedString alloc] initWithString:plain];
    if (self.isFieldEditor) {
        id host = ((NSMutableDictionary *)_ivars)[NSTextFieldEditorHostKey];
        SEL selector = sel_registerName(
            "textView:shouldChangeTextInRange:replacementString:");
        if (host != nil && [host respondsToSelector:selector] &&
            !((BOOL (*)(id, SEL, id, NSRange, id))objc_msgSend)(
                host, selector, self, range, plain))
            return;
    }
    id<NSTextDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(textView:shouldChangeTextInRange:replacementString:)] &&
        ![delegate textView:self shouldChangeTextInRange:range replacementString:plain])
        return;
    NSMutableAttributedString *updated = [self.attributedString mutableCopy];
    [updated replaceCharactersInRange:range withAttributedString:replacement];
    [self setAttributedString:updated];
    self.selectedRange = NSMakeRange(range.location + replacement.length, 0);
    [self didChangeText];
}

- (void)didChangeText
{
    [self setNeedsDisplay:YES];
    id<NSTextDelegate> delegate = self.delegate;
    SEL changed = @selector(textDidChange:);
    if ([delegate respondsToSelector:changed])
        [delegate textDidChange:nil];
    if (self.isFieldEditor) {
        id host = ((NSMutableDictionary *)_ivars)[NSTextFieldEditorHostKey];
        if ([host respondsToSelector:changed])
            ((void (*)(id, SEL, id))objc_msgSend)(host, changed, nil);
    }
}

- (void)replaceCharactersInRange:(NSRange)range withRTF:(NSData *)rtf
{
    NSAttributedString *decoded = NSTextReadDocument(rtf, @"NSRTFTextDocumentType");
    if (decoded != nil)
        [self replaceCharactersInRange:range withAttributedString:decoded];
}

- (void)replaceCharactersInRange:(NSRange)range withRTFD:(NSData *)rtfd
{
    NSAttributedString *decoded =
        NSTextReadDocument(rtfd, @"NSRTFDTextDocumentType");
    if (decoded != nil)
        [self replaceCharactersInRange:range withAttributedString:decoded];
}

- (void)scrollRangeToVisible:(NSRange)range
{
    NSUInteger length = self.string.length;
    if (range.location > length)
        return;
    if (range.length > length - range.location)
        range.length = length - range.location;

    ((NSMutableDictionary *)_ivars)[NSTextVisibleRangeKey] =
        NSStringFromRange(range);
    NSView *ancestor = self.superview;
    while (ancestor != nil) {
        if ([ancestor respondsToSelector:@selector(documentView)] &&
            [ancestor respondsToSelector:@selector(bounds)] &&
            [ancestor respondsToSelector:@selector(scrollToPoint:)]) {
            NSRect bounds = ancestor.bounds;
            NSRect visible = [self convertRect:bounds fromView:ancestor];
            // Prefer TextKit's native character-range geometry when the
            // platform provides it; CoreText measurement is the portable
            // fallback for this implementation.
            SEL boundsSelector = sel_registerName("_boundsForCharacterRange:");
            if ([self respondsToSelector:boundsSelector]) {
                NSRect target = ((NSRect (*)(id, SEL, NSRange))objc_msgSend)(
                    self, boundsSelector, range);
                if (!NSIsEmptyRect(target)) {
                    NSRect targetInScroll = [self convertRect:target
                                                        toView:ancestor];
                    if (targetInScroll.origin.y < bounds.origin.y)
                        bounds.origin.y = targetInScroll.origin.y;
                    else if (NSMaxY(targetInScroll) > NSMaxY(bounds))
                        bounds.origin.y += NSMaxY(targetInScroll) - NSMaxY(bounds);
                    ((void (*)(id, SEL, NSPoint))objc_msgSend)(
                        ancestor, @selector(scrollToPoint:), bounds.origin);
                    SEL reflect = sel_registerName("reflectScrolledClipView:");
                    NSView *parent = ancestor.superview;
                    if ([parent respondsToSelector:reflect])
                        ((void (*)(id, SEL, id))objc_msgSend)(parent, reflect,
                                                              ancestor);
                    break;
                }
            }
            NSAttributedString *content = self.attributedString;
            NSUInteger start = range.location;
            NSUInteger end = NSMaxRange(range);
            NSString *prefix = [content.string substringToIndex:start];
            NSString *selected = [content.string substringWithRange:
                NSMakeRange(start, end - start)];
            SEL measure = sel_registerName("boundingRectWithSize:options:");
            NSSize unconstrained = NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX);
            NSRect target = NSZeroRect;
            if ([prefix respondsToSelector:measure] &&
                [selected respondsToSelector:measure]) {
                NSRect before = ((NSRect (*)(id, SEL, NSSize, NSUInteger))
                    objc_msgSend)(prefix, measure, unconstrained, 1);
                NSRect fragment = ((NSRect (*)(id, SEL, NSSize, NSUInteger))
                    objc_msgSend)(selected, measure, unconstrained, 1);
                target = NSMakeRect(before.origin.x, before.origin.y,
                    MAX(fragment.size.width, 1.0), MAX(fragment.size.height, 1.0));
            }
            if (target.origin.y < visible.origin.y)
                bounds.origin.y = target.origin.y;
            else if (NSMaxY(target) > NSMaxY(visible))
                bounds.origin.y += NSMaxY(target) - NSMaxY(visible);
            ((void (*)(id, SEL, NSPoint))objc_msgSend)(
                ancestor, @selector(scrollToPoint:), bounds.origin);
            SEL reflect = sel_registerName("reflectScrolledClipView:");
            NSView *parent = ancestor.superview;
            if ([parent respondsToSelector:reflect])
                ((void (*)(id, SEL, id))objc_msgSend)(parent, reflect, ancestor);
            break;
        }
        ancestor = ancestor.superview;
    }
}

- (void)insertText:(id)value
{
    if (![value isKindOfClass:[NSString class]])
        return;
    NSRange range = self.selectedRange;
    [self replaceCharactersInRange:range withString:value];
}

- (void)copy:(id)sender
{
    (void)sender;
    NSRange range = self.selectedRange;
    if (range.length == 0 || !NSTextValidRange(range, self.string.length))
        return;
    NSPasteboard *board = [NSPasteboard generalPasteboard];
    [board clearContents];
    [board setString:[self.string substringWithRange:range] forType:NSTextPasteboardType];
}

- (void)cut:(id)sender
{
    if (!self.isEditable)
        return;
    [self copy:sender];
    [self deleteSelection:sender];
}

- (void)paste:(id)sender
{
    (void)sender;
    NSString *string = [[NSPasteboard generalPasteboard]
        stringForType:NSTextPasteboardType];
    if (string != nil)
        [self insertText:string];
}

- (void)deleteSelection:(id)sender
{
    (void)sender;
    NSRange range = self.selectedRange;
    if (range.length != 0)
        [self replaceCharactersInRange:range withString:@""];
}

- (void)alignLeft:(id)sender { (void)sender; self.alignment = 0; }
- (void)alignCenter:(id)sender { (void)sender; self.alignment = 2; }
- (void)alignRight:(id)sender { (void)sender; self.alignment = 1; }
- (void)selectAll:(id)sender
{
    (void)sender;
    if (self.isSelectable)
        self.selectedRange = NSMakeRange(0, self.string.length);
}

- (NSString *)RTFFromRange:(NSRange)range
{
    if (!self.isRichText)
        return nil;
    NSUInteger length = self.attributedString.length;
    if (!NSTextValidRange(range, length))
        return nil;
    return (NSString *)NSTextWriteDocument(self.attributedString, range,
                                            @"NSRTFTextDocumentType");
}
- (NSString *)RTFDFromRange:(NSRange)range
{
    if (!self.isRichText)
        return nil;
    NSUInteger length = self.attributedString.length;
    if (!NSTextValidRange(range, length))
        return nil;
    return (NSString *)NSTextWriteDocument(self.attributedString, range,
                                            @"NSRTFDTextDocumentType");
}

- (BOOL)readRTFDFromFile:(NSString *)path
{
    if (![path isKindOfClass:[NSString class]])
        return NO;
    NSData *data = [NSData dataWithContentsOfFile:path];
    NSAttributedString *decoded = NSTextReadDocument(data, @"NSRTFDTextDocumentType");
    if (decoded == nil)
        decoded = NSTextReadDocument(data, @"NSRTFTextDocumentType");
    if (decoded == nil)
        return NO;
    self.attributedString = decoded;
    return YES;
}

- (BOOL)writeRTFDToFile:(NSString *)path atomically:(BOOL)atomically
{
    if (![path isKindOfClass:[NSString class]])
        return NO;
    NSData *data = NSTextWriteDocument(self.attributedString,
        NSMakeRange(0, self.attributedString.length), @"NSRTFDTextDocumentType");
    if (data == nil)
        return NO;
    return [data writeToFile:path atomically:atomically];
}
- (void)checkSpelling:(id)sender
{
    (void)sender;
    (void)[[NSSpellChecker sharedSpellChecker]
        checkSpellingOfString:self.string startingAt:0];
}
- (void)changeSpelling:(id)sender
{
    (void)sender;
    NSRange selection = self.selectedRange;
    if (selection.length == 0 || selection.location > self.string.length ||
        selection.length > self.string.length - selection.location)
        return;
    NSString *word = [self.string substringWithRange:selection];
    NSArray *guesses = [[NSSpellChecker sharedSpellChecker] guessesForWord:word];
    if (guesses.count != 0)
        [self replaceCharactersInRange:selection withString:guesses[0]];
}
- (void)ignoreSpelling:(id)sender
{
    (void)sender;
    NSRange selection = self.selectedRange;
    if (selection.length == 0 || selection.location > self.string.length ||
        selection.length > self.string.length - selection.location)
        return;
    NSSpellChecker *checker = [NSSpellChecker sharedSpellChecker];
    [checker ignoreWord:[self.string substringWithRange:selection]
        inSpellDocumentWithTag:0];
}
- (void)delete:(id)sender
{
    [self deleteSelection:sender];
}
- (void)showGuessPanel:(id)sender
{
    (void)sender;
    NSRange selection = self.selectedRange;
    if (!NSTextValidRange(selection, self.string.length) || selection.length == 0)
        return;
    NSString *word = [self.string substringWithRange:selection];
    // TODO: Present guesses once the windowing backend exposes a spelling-panel
    // presentation API; NSSpellChecker currently only supplies guess strings.
    (void)[[NSSpellChecker sharedSpellChecker] guessesForWord:word];
}

@end
