// SPDX-License-Identifier: MIT
#import <AppKit/NSText.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSAttributedString.h>
#import <objc/message.h>
#import <objc/runtime.h>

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

@interface NSTextWeakReference : NSObject {
@public
    __weak id value;
}
@end

@implementation NSTextWeakReference
@end

@implementation NSText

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
    return reference->value;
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
    [self setNeedsDisplay:YES];
    SEL changed = @selector(textDidChange:);
    if ([delegate respondsToSelector:changed])
        [delegate textDidChange:nil];
    if (self.isFieldEditor) {
        id host = ((NSMutableDictionary *)_ivars)[NSTextFieldEditorHostKey];
        if ([host respondsToSelector:changed])
            ((void (*)(id, SEL, id))objc_msgSend)(host, changed, nil);
    }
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
    [self setNeedsDisplay:YES];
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
    (void)range;
    (void)rtf;
    // TODO: RTF import requires Foundation's document-attribute APIs, not
    // declared by the current SDK surface.
}

- (void)replaceCharactersInRange:(NSRange)range withRTFD:(NSData *)rtfd
{
    (void)range;
    (void)rtfd;
    // TODO: RTFD import additionally requires attachment decoding support.
}

- (void)scrollRangeToVisible:(NSRange)range
{
    NSUInteger length = self.string.length;
    if (range.location > length)
        return;
    if (range.length > length - range.location)
        range.length = length - range.location;

    // TODO: Forward the validated character range to a text layout manager;
    // NSText's Tahoe entry point delegates visibility to private layout state.
    ((NSMutableDictionary *)_ivars)[@"visibleCharacterRange"] =
        NSStringFromRange(range);
}

- (void)insertText:(id)value
{
    if (![value isKindOfClass:[NSString class]])
        return;
    NSRange range = self.selectedRange;
    [self replaceCharactersInRange:range withString:value];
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
    if (!self.isRichText)
        return nil;
    NSUInteger length = self.attributedString.length;
    if (range.location > length || range.length > length - range.location)
        return nil;
    // TODO: Foundation document export is not exposed by the staged SDK.
    return nil;
}
- (NSString *)RTFDFromRange:(NSRange)range
{
    if (!self.isRichText)
        return nil;
    NSUInteger length = self.attributedString.length;
    if (range.location > length || range.length > length - range.location)
        return nil;
    (void)range;
    // TODO: Foundation RTFD export and attachment serialization are unavailable.
    return nil;
}
- (void)changeSpelling:(id)sender { (void)sender; }
- (void)ignoreSpelling:(id)sender { (void)sender; }
- (void)delete:(id)sender
{
    [self deleteSelection:sender];
}
- (void)showGuessPanel:(id)sender { (void)sender; }

@end
