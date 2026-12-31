// SPDX-License-Identifier: MIT
#import <AppKit/NSTextField.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSText.h>
#import "NSTextFieldInput.h"
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTTypesetter.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>
#import <stdlib.h>

static char PearsTextFieldPropertiesKey;
static NSMapTable *PearsTextFieldDelegates;
static NSString * const PearsTextFieldAttributedPlaceholderKey = @"placeholderAttributedString";
NSString * const NSControlTextDidEndEditingNotification =
    @"NSControlTextDidEndEditingNotification";
NSString * const NSControlTextDidChangeNotification =
    @"NSControlTextDidChangeNotification";
NSString * const NSControlTextDidBeginEditingNotification =
    @"NSControlTextDidBeginEditingNotification";

static NSMapTable *PearsTextFieldDelegateMap(void)
{
    @synchronized ([NSTextField class]) {
        if (PearsTextFieldDelegates == nil)
            PearsTextFieldDelegates = [NSMapTable weakToWeakObjectsMapTable];
        return PearsTextFieldDelegates;
    }
}
static NSRange PearsTextFieldClampRange(NSRange range, NSUInteger length)
{
    NSUInteger location = MIN(range.location, length);
    NSUInteger remaining = length - location;
    return NSMakeRange(location, MIN(range.length, remaining));
}

static NSMutableDictionary *PearsTextFieldProperties(NSTextField *field, BOOL create)
{
    NSMutableDictionary *properties = objc_getAssociatedObject(field, &PearsTextFieldPropertiesKey);
    if (properties == nil && create) {
        properties = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(field, &PearsTextFieldPropertiesKey, properties,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return properties;
}

@implementation NSTextField

+ (instancetype)textFieldWithString:(NSString *)string
{
    NSTextField *field = [[self alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    field.stringValue = string;
    return field;
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _maximumNumberOfLines = 1;
        _shouldUpdateCachedLanguageAwareOutsets = 1;
        _shouldCheckCurrentContentsForBoundsOutsets = 1;
    }
    return self;
}

- (NSString *)stringValue
{
    return [super stringValue];
}

- (void)setStringValue:(NSString *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, NO);
    [properties removeObjectForKey:@"attributedStringValue"];
    [super setStringValue:value];
    [self setNeedsDisplay:YES];
}

- (NSAttributedString *)attributedStringValue
{
    NSAttributedString *stored = PearsTextFieldProperties(self, NO)[@"attributedStringValue"];
    if (stored != nil)
        return stored;
    return [[NSAttributedString alloc] initWithString:self.stringValue ?: @""];
}

- (void)setAttributedStringValue:(NSAttributedString *)value
{
    if (value != nil && ![value isKindOfClass:[NSAttributedString class]])
        return;
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) {
        [properties removeObjectForKey:@"attributedStringValue"];
        [super setStringValue:@""];
    } else {
        properties[@"attributedStringValue"] = [value copy];
        [super setStringValue:value.string ?: @""];
    }
    [self setNeedsDisplay:YES];
}

- (id)objectValue
{
    return [super objectValue];
}

- (void)setObjectValue:(id)value
{
    [super setObjectValue:value];
    [self setNeedsDisplay:YES];
}

#define FIELD_BOOL_PROPERTY(Name, key, defaultValue) \
- (BOOL)is##Name { return PearsTextFieldProperties(self, NO)[@key] ? \
    [PearsTextFieldProperties(self, NO)[@key] boolValue] : (defaultValue); } \
- (void)set##Name:(BOOL)value { PearsTextFieldProperties(self, YES)[@key] = @(value); \
    [self setNeedsDisplay:YES]; }

FIELD_BOOL_PROPERTY(Editable, "editable", NO)
FIELD_BOOL_PROPERTY(Selectable, "selectable", YES)
FIELD_BOOL_PROPERTY(Bezeled, "bezeled", YES)
FIELD_BOOL_PROPERTY(Bordered, "bordered", YES)

- (BOOL)drawsBackground
{
    id value = PearsTextFieldProperties(self, NO)[@"drawsBackground"];
    return value == nil ? YES : [value boolValue];
}

- (void)setDrawsBackground:(BOOL)value
{
    PearsTextFieldProperties(self, YES)[@"drawsBackground"] = @(value);
    [self setNeedsDisplay:YES];
}

- (NSString *)placeholderString
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, NO);
    NSString *plain = properties[@"placeholderString"];
    if (plain != nil)
        return plain;
    return [properties[PearsTextFieldAttributedPlaceholderKey] string];
}
- (void)setPlaceholderString:(NSString *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    [properties removeObjectForKey:PearsTextFieldAttributedPlaceholderKey];
    if (value == nil)
        [properties removeObjectForKey:@"placeholderString"];
    else
        properties[@"placeholderString"] = [value copy];
    [self setNeedsDisplay:YES];
}
- (NSAttributedString *)placeholderAttributedString
{
    return PearsTextFieldProperties(self, NO)[PearsTextFieldAttributedPlaceholderKey];
}
- (void)setPlaceholderAttributedString:(NSAttributedString *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) {
        [properties removeObjectForKey:PearsTextFieldAttributedPlaceholderKey];
        [properties removeObjectForKey:@"placeholderString"];
    } else {
        properties[PearsTextFieldAttributedPlaceholderKey] = [value copy];
        properties[@"placeholderString"] = [value.string copy];
    }
    [self setNeedsDisplay:YES];
}
- (NSArray *)placeholderStrings
{
    return PearsTextFieldProperties(self, NO)[@"placeholderStrings"];
}
- (void)setPlaceholderStrings:(NSArray *)values
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (values == nil)
        [properties removeObjectForKey:@"placeholderStrings"];
    else
        properties[@"placeholderStrings"] = [values copy];
    [self setNeedsDisplay:YES];
}
- (NSArray *)placeholderAttributedStrings
{
    return PearsTextFieldProperties(self, NO)[@"placeholderAttributedStrings"];
}
- (void)setPlaceholderAttributedStrings:(NSArray *)values
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (values == nil)
        [properties removeObjectForKey:@"placeholderAttributedStrings"];
    else
        properties[@"placeholderAttributedStrings"] = [values copy];
    [self setNeedsDisplay:YES];
}
- (NSColor *)backgroundColor { return PearsTextFieldProperties(self, NO)[@"backgroundColor"]; }
- (void)setBackgroundColor:(NSColor *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) [properties removeObjectForKey:@"backgroundColor"];
    else properties[@"backgroundColor"] = [value copy];
    [self setNeedsDisplay:YES];
}
- (NSColor *)textColor { return PearsTextFieldProperties(self, NO)[@"textColor"]; }
- (void)setTextColor:(NSColor *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) [properties removeObjectForKey:@"textColor"];
    else properties[@"textColor"] = [value copy];
    [self setNeedsDisplay:YES];
}
- (long long)textAlignment { return [PearsTextFieldProperties(self, NO)[@"textAlignment"] longLongValue]; }
- (void)setTextAlignment:(long long)value
{
    if (self.textAlignment == value)
        return;

    PearsTextFieldProperties(self, YES)[@"textAlignment"] = @(value);
    [self setNeedsDisplay:YES];
}
- (unsigned long long)lineBreakStrategy
{
    return [PearsTextFieldProperties(self, NO)[@"lineBreakStrategy"] unsignedLongLongValue];
}
- (void)setLineBreakStrategy:(unsigned long long)value
{
    // AppKit's strategy mask uses independent bits: push-out, hangul-word
    // priority, standard hyphenation, and push-in. Preserve unknown bits.
    if (self.lineBreakStrategy == value)
        return;

    PearsTextFieldProperties(self, YES)[@"lineBreakStrategy"] = @(value);
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}
- (unsigned long long)bezelStyle
{
    id value = PearsTextFieldProperties(self, NO)[@"bezelStyle"];
    return value == nil ? 0 : [value unsignedLongLongValue];
}
- (void)setBezelStyle:(unsigned long long)value
{
    PearsTextFieldProperties(self, YES)[@"bezelStyle"] = @(value);
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}
- (unsigned long long)controlSize
{
    id value = PearsTextFieldProperties(self, NO)[@"controlSize"];
    return value == nil ? 0 : [value unsignedLongLongValue];
}
- (void)setControlSize:(unsigned long long)value
{
    PearsTextFieldProperties(self, YES)[@"controlSize"] = @(value);
    [self setNeedsDisplay:YES];
    [self invalidateIntrinsicContentSize];
}
- (long long)maximumNumberOfLines { return _maximumNumberOfLines; }
- (void)setMaximumNumberOfLines:(long long)value
{
    _maximumNumberOfLines = MAX(0, value);
    [self setNeedsDisplay:YES];
}

- (id<NSTextFieldDelegate>)delegate
{
    @synchronized ([NSTextField class]) {
        return [PearsTextFieldDelegateMap() objectForKey:self];
    }
}

- (void)setDelegate:(id<NSTextFieldDelegate>)delegate
{
    @synchronized ([NSTextField class]) {
        NSMapTable *delegates = PearsTextFieldDelegateMap();
        if (delegate == nil)
            [delegates removeObjectForKey:self];
        else
            [delegates setObject:delegate forKey:self];
    }
}

- (void)selectText:(id)sender
{
    PearsTextFieldInputSelectText(self, sender);
}

- (void)textDidChange:(NSNotification *)notification
{
    NSText *editor = [self respondsToSelector:@selector(fieldEditor)] ?
        ((id (*)(id, SEL))objc_msgSend)(self, @selector(fieldEditor)) : nil;
    if (editor != nil && (id)editor != (id)self &&
        ![editor.string isEqualToString:self.stringValue]) {
        [super setStringValue:editor.string ?: @""];
        [self setNeedsDisplay:YES];
    }

    id<NSTextFieldDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(controlTextDidChange:)])
        [delegate controlTextDidChange:notification];

    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSControlTextDidChangeNotification
                      object:self
                    userInfo:notification.userInfo];
    [self setNeedsDisplay:YES];
}

- (void)textDidBeginEditing:(NSNotification *)notification
{
    id<NSTextFieldDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(controlTextDidBeginEditing:)])
        [delegate controlTextDidBeginEditing:notification];

    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSControlTextDidBeginEditingNotification
                      object:self
                    userInfo:notification.userInfo];
}

- (void)textDidEndEditing:(NSNotification *)notification
{
    id<NSTextFieldDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(controlTextDidEndEditing:)])
        [delegate controlTextDidEndEditing:notification];

    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSControlTextDidEndEditingNotification
                      object:self
                    userInfo:notification.userInfo];
    [self setNeedsDisplay:YES];
    if (self.action != NULL)
        [self sendAction:self.action to:self.target];
}

- (void)textView:(id)view doCommandBySelector:(SEL)selector
{
    id<NSTextFieldDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:
            @selector(control:textView:doCommandBySelector:)])
        (void)[delegate control:self textView:view doCommandBySelector:selector];
}

- (struct CGRect)drawingRectForBounds:(struct CGRect)bounds
{
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(drawingRectForBounds:)])
        return [cell drawingRectForBounds:bounds];
    return bounds;
}

- (struct CGRect)titleRectForBounds:(struct CGRect)bounds
{
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(titleRectForBounds:)])
        return [cell titleRectForBounds:bounds];
    return [self drawingRectForBounds:bounds];
}

- (BOOL)textShouldBeginEditing:(id)editor
{
    if (!self.isEnabled || (!self.isEditable && !self.isSelectable))
        return NO;

    id<NSTextFieldDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(control:textShouldBeginEditing:)])
        return [delegate control:self textShouldBeginEditing:editor];
    return YES;
}

- (BOOL)textView:(id)view shouldChangeTextInRange:(NSRange)range
replacementString:(NSString *)string
{
    (void)view;
    if (!self.isEnabled || !self.isEditable)
        return NO;
    id<NSTextFieldDelegate> delegate = self.delegate;
    BOOL allowed = ![delegate respondsToSelector:
        @selector(control:textView:shouldChangeTextInRange:replacementString:)] ||
        [delegate control:self textView:view shouldChangeTextInRange:range
        replacementString:string];
    return allowed;
}

- (void)markedTextDidChange:(NSNotification *)notification
{
    (void)notification;
    [self setNeedsDisplay:YES];
}

- (BOOL)textShouldEndEditing:(id)editor
{
    if (!self.isEnabled)
        return NO;

    id<NSTextFieldDelegate> delegate = self.delegate;
    SEL marked = sel_registerName("hasMarkedText");
    if ([editor respondsToSelector:marked] &&
        ((BOOL (*)(id, SEL))objc_msgSend)(editor, marked)) {
        if ([delegate respondsToSelector:
                @selector(control:didFailToValidatePartialString:errorDescription:)])
            [delegate control:self didFailToValidatePartialString:self.stringValue
                errorDescription:@"Text input composition must be committed first."];
        return NO;
    }
    if ([delegate respondsToSelector:@selector(control:textShouldEndEditing:)])
        if (![delegate control:self textShouldEndEditing:editor])
            return NO;
    SEL formatterSelector = sel_registerName("formatter");
    id formatter = [self respondsToSelector:formatterSelector] ?
        ((id (*)(id, SEL))objc_msgSend)(self, formatterSelector) : nil;
    id cell = self.cell;
    if (formatter == nil && [cell respondsToSelector:formatterSelector])
        formatter = ((id (*)(id, SEL))objc_msgSend)(cell, formatterSelector);
    SEL parseSelector = sel_registerName(
        "getObjectValue:forString:errorDescription:");
    if (formatter != nil && [formatter respondsToSelector:parseSelector]) {
        id parsedObject = nil;
        id errorDescription = nil;
        BOOL parsed = ((BOOL (*)(id, SEL, id *, id, id *))objc_msgSend)(
            formatter, parseSelector, &parsedObject, self.stringValue,
            &errorDescription);
        if (!parsed) {
            if ([delegate respondsToSelector:
                    @selector(control:didFailToFormatString:errorDescription:)])
                [delegate control:self didFailToFormatString:self.stringValue
                    errorDescription:errorDescription ?: @"The field value could not be formatted."];
            return NO;
        }
        [super setObjectValue:parsedObject];
    }
    if ([delegate respondsToSelector:@selector(control:isValidObject:)] &&
        ![delegate control:self isValidObject:self.objectValue]) {
        if ([delegate respondsToSelector:
                @selector(control:didFailToFormatString:errorDescription:)])
            [delegate control:self didFailToFormatString:self.stringValue
                errorDescription:@"The field value is invalid."];
        return NO;
    }
    return YES;
}

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;

    NSRect bounds = self.bounds;
    if (self.drawsBackground) {
        NSColor *background = self.backgroundColor ?: [NSColor textBackgroundColor];
        [background setFill];
        NSRectFill(bounds);
    }
    if (self.cell != nil) {
        [(NSCell *)self.cell drawWithFrame:bounds inView:self];
    } else if (self.isBordered || self.isBezeled) {
        [[NSColor grayColor] setStroke];
        NSFrameRect(bounds);
    }

    NSString *text = self.stringValue;
    BOOL placeholder = text.length == 0;
    NSAttributedString *attributedPlaceholder = nil;
    if (placeholder) {
        attributedPlaceholder = self.placeholderAttributedString;
        text = attributedPlaceholder == nil ? self.placeholderString :
            attributedPlaceholder.string;
    }
    BOOL focused = self.window.firstResponder == self &&
        (self.isSelectable || self.isEditable);
    if (text.length == 0 && !focused)
        return;
    if (text == nil)
        text = @"";

    // NSCell control sizes are regular (0), small (1), mini (2), and large (3).
    // Unknown values retain regular metrics rather than narrowing the layout.
    double fontSize = self.controlSize == 1 ? 11.0 :
        self.controlSize == 2 ? 9.0 : self.controlSize == 3 ? 15.0 : 13.0;
    NSRect textBounds = [self drawingRectForBounds:bounds];
    double left = textBounds.origin.x;
    double right = NSMaxX(textBounds);
    double availableWidth = fmax(0.0, right - left);
    long long alignment = self.textAlignment;
    NSRange selected = placeholder ? NSMakeRange(0, 0) :
        PearsTextFieldClampRange(self.selectedRange, text.length);
    NSColor *color = self.textColor ?: (placeholder ? [NSColor grayColor] : [NSColor textColor]);
    CTLineRef emptyLine = NULL;
    NSMutableAttributedString *attributed = nil;
    NSAttributedString *storedAttributed =
        placeholder ? nil : PearsTextFieldProperties(self, NO)[@"attributedStringValue"];
    if (placeholder && attributedPlaceholder != nil)
        attributed = [attributedPlaceholder mutableCopy];
    else if (storedAttributed != nil &&
             [storedAttributed.string isEqualToString:text])
        attributed = [storedAttributed mutableCopy];
    else {
        attributed = [[NSMutableAttributedString alloc] initWithString:text];
    }
    NSRange defaultFontRange = NSMakeRange(0, 0);
    if (attributed.length == 0 ||
        [attributed attribute:(__bridge NSString *)kCTFontAttributeName
                      atIndex:0 effectiveRange:&defaultFontRange] == nil) {
        CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, fontSize, NULL);
        if (font == NULL)
            return;
        if (attributed.length != 0)
            [attributed addAttribute:(__bridge NSString *)kCTFontAttributeName
                               value:(__bridge id)font
                               range:NSMakeRange(0, attributed.length)];
        NSDictionary *emptyAttributes = @{
            (__bridge id)kCTFontAttributeName: (__bridge id)font
        };
        if (attributed.length == 0) {
            NSAttributedString *empty = [[NSAttributedString alloc]
                initWithString:@"" attributes:emptyAttributes];
            emptyLine = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)empty);
        }
        CFRelease(font);
    }

    CTTypesetterRef typesetter = CTTypesetterCreateWithAttributedString(
        (__bridge CFAttributedStringRef)attributed);
    if (typesetter == NULL) {
        if (emptyLine != NULL)
            CFRelease(emptyLine);
        return;
    }
    double lineHeight = 16.0;
    double visibleEstimate = ceil(fmax(0.0, textBounds.size.height) / lineHeight) + 1.0;
    NSUInteger textLineLimit = MAX((NSUInteger)1, attributed.length);
    NSUInteger visibleLimit = !isfinite(visibleEstimate) ||
        visibleEstimate >= (double)textLineLimit ? textLineLimit :
        MAX((NSUInteger)1, (NSUInteger)visibleEstimate);
    NSUInteger lineLimit = self.maximumNumberOfLines > 0 ?
        MIN((NSUInteger)self.maximumNumberOfLines, visibleLimit) : visibleLimit;
    if (lineLimit > SIZE_MAX / sizeof(CTLineRef)) {
        CFRelease(typesetter);
        if (emptyLine != NULL)
            CFRelease(emptyLine);
        return;
    }
    CTLineRef *lines = calloc(lineLimit, sizeof(*lines));
    CFRange *ranges = calloc(lineLimit, sizeof(*ranges));
    double *ascents = calloc(lineLimit, sizeof(*ascents));
    double *descents = calloc(lineLimit, sizeof(*descents));
    double *leadings = calloc(lineLimit, sizeof(*leadings));
    double *widths = calloc(lineLimit, sizeof(*widths));
    if (lines == NULL || ranges == NULL || ascents == NULL || descents == NULL ||
        leadings == NULL || widths == NULL) {
        free(lines); free(ranges); free(ascents); free(descents); free(leadings); free(widths);
        CFRelease(typesetter);
        if (emptyLine != NULL)
            CFRelease(emptyLine);
        return;
    }

    NSUInteger lineCount = 0;
    CFIndex textIndex = 0;
    NSUInteger textLength = attributed.length;
    BOOL wrapLines = self.maximumNumberOfLines != 1;
    while (lineCount < lineLimit && textIndex < (CFIndex)textLength) {
        CFIndex lineLength = wrapLines ?
            CTTypesetterSuggestLineBreak(typesetter, textIndex, availableWidth) :
            (CFIndex)textLength - textIndex;
        if (lineLength <= 0)
            lineLength = 1;
        lines[lineCount] = CTTypesetterCreateLine(typesetter,
            CFRangeMake(textIndex, lineLength));
        if (lines[lineCount] == NULL)
            break;
        ranges[lineCount] = CTLineGetStringRange(lines[lineCount]);
        if (ranges[lineCount].length <= 0) {
            CFRelease(lines[lineCount]);
            lines[lineCount] = NULL;
            break;
        }
        widths[lineCount] = CTLineGetTypographicBounds(lines[lineCount],
            &ascents[lineCount], &descents[lineCount], &leadings[lineCount]);
        textIndex = ranges[lineCount].location + ranges[lineCount].length;
        lineCount++;
    }
    if (lineCount == 0 && emptyLine != NULL) {
        lines[0] = emptyLine;
        emptyLine = NULL;
        (void)CTLineGetTypographicBounds(lines[0], &ascents[0], &descents[0],
                                         &leadings[0]);
        ranges[0] = CFRangeMake(0, 0);
        widths[0] = 0.0;
        lineCount = 1;
    }
    if (emptyLine != NULL)
        CFRelease(emptyLine);

    double totalHeight = 0.0;
    for (NSUInteger index = 0; index < lineCount; index++)
        totalHeight += ascents[index] + descents[index] + leadings[index];
    double textBottom = bounds.origin.y + (bounds.size.height - totalHeight) / 2.0;
    double cursorTop = textBottom + totalHeight;
    CGContextSaveGState(context);
    CGContextClipToRect(context, CGRectMake(left, bounds.origin.y,
                                            availableWidth, bounds.size.height));
    // AppKit strategy bits are preserved by the property. CoreText line
    // breaking is the fallback for each strategy because the staged headers
    // expose no paragraph-level equivalents for the AppKit preferences.
    BOOL caretDrawn = NO;
    for (NSUInteger index = 0; index < lineCount; index++) {
        CTLineRef line = lines[index];
        CFRange lineRange = ranges[index];
        double width = widths[index];
        double ascent = ascents[index];
        double descent = descents[index];
        double leading = leadings[index];
        double x = left;
        if (width <= availableWidth && alignment == 1)
            x = right - width;
        else if (width <= availableWidth && alignment == 2)
            x = left + (availableWidth - width) / 2.0;
        cursorTop -= ascent;
        double baseline = cursorTop;
        cursorTop -= descent + leading;

        NSUInteger lineStart = (NSUInteger)lineRange.location;
        NSUInteger lineEnd = lineStart + (NSUInteger)lineRange.length;
        NSUInteger selectionStart = MAX(selected.location, lineStart);
        NSUInteger selectionEnd = MIN(NSMaxRange(selected), lineEnd);
        BOOL lineSelected = focused && selectionStart < selectionEnd;
        double selectedStart = 0.0;
        double selectedEnd = 0.0;
        if (lineSelected) {
            selectedStart = CTLineGetOffsetForStringIndex(line,
                (CFIndex)selectionStart, NULL);
            selectedEnd = CTLineGetOffsetForStringIndex(line,
                (CFIndex)selectionEnd, NULL);
            [[NSColor selectedControlColor] setFill];
            NSRectFill(NSMakeRect(x + selectedStart, baseline - descent,
                                  fmax(1.0, selectedEnd - selectedStart),
                                  ascent + descent));
        }

        [color setFill];
        CGContextSetTextPosition(context, x, baseline);
        CTLineDraw(line, context);
        if (lineSelected) {
            CGContextSaveGState(context);
            CGContextClipToRect(context, CGRectMake(x + selectedStart,
                baseline - descent, fmax(1.0, selectedEnd - selectedStart),
                ascent + descent));
            [[NSColor selectedControlTextColor] setFill];
            CGContextSetTextPosition(context, x, baseline);
            CTLineDraw(line, context);
            CGContextRestoreGState(context);
        }
        NSUInteger caret = selected.location;
        if (focused && selected.length == 0 && !caretDrawn &&
            caret >= lineStart && caret <= lineEnd) {
            double caretOffset = CTLineGetOffsetForStringIndex(line,
                (CFIndex)caret, NULL);
            [[NSColor textColor] setFill];
            NSRectFill(NSMakeRect(x + caretOffset, baseline - descent, 1.0,
                                  ascent + descent));
            caretDrawn = YES;
        }
    }
    CGContextRestoreGState(context);
    for (NSUInteger index = 0; index < lineCount; index++)
        if (lines[index] != NULL)
            CFRelease(lines[index]);
    free(lines); free(ranges); free(ascents); free(descents); free(leadings); free(widths);
    CFRelease(typesetter);
}

@end
