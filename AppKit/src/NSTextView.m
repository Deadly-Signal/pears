// SPDX-License-Identifier: MIT
#import <AppKit/NSTextView.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSNull.h>
#import <CoreText/CTFramesetter.h>
#import <CoreText/CTLine.h>
#import <CoreGraphics/CGPath.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>
#import <stdlib.h>

static NSString * const NSTextViewContainerKey = @"NSTextViewContainer";
static NSString * const NSTextViewTypingAttributesKey = @"NSTextViewTypingAttributes";
static NSString * const NSTextViewInsetKey = @"NSTextViewInset";
static NSString * const NSTextViewEditableKey = @"NSTextViewEditable";
static NSString * const NSTextViewSelectableKey = @"NSTextViewSelectable";
static NSString * const NSTextViewRichTextKey = @"NSTextViewRichText";

static char NSTextViewStateKey;

static NSMutableDictionary *NSTextViewState(NSTextView *view)
{
    NSMutableDictionary *state = objc_getAssociatedObject(view, &NSTextViewStateKey);
    if (state == nil) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(view, &NSTextViewStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSTextView

- (instancetype)initWithFrame:(NSRect)frame
{
    return [self initWithFrame:frame textContainer:nil];
}

- (instancetype)initWithFrame:(NSRect)frame textContainer:(NSTextContainer *)container
{
    self = [super initWithFrame:frame];
    if (self == nil)
        return nil;
    NSMutableDictionary *state = NSTextViewState(self);
    state[NSTextViewContainerKey] = container ?: (id)[NSNull null];
    state[NSTextViewTypingAttributesKey] = @{};
    state[NSTextViewInsetKey] = NSStringFromSize(NSMakeSize(0.0, 0.0));
    state[NSTextViewEditableKey] = @YES;
    state[NSTextViewSelectableKey] = @YES;
    state[NSTextViewRichTextKey] = @YES;
    self.drawsBackground = YES;
    self.backgroundColor = [NSColor textBackgroundColor];
    return self;
}

- (NSTextContainer *)textContainer
{
    id value = NSTextViewState(self)[NSTextViewContainerKey];
    return value == [NSNull null] ? nil : value;
}

- (void)setTextContainer:(NSTextContainer *)container
{
    NSTextViewState(self)[NSTextViewContainerKey] =
        container ?: (id)[NSNull null];
    [self setNeedsDisplay:YES];
}

- (NSAttributedString *)attributedString
{
    return [super attributedString];
}

- (NSDictionary *)typingAttributes
{
    return NSTextViewState(self)[NSTextViewTypingAttributesKey] ?: @{};
}

- (void)setTypingAttributes:(NSDictionary *)attributes
{
    NSTextViewState(self)[NSTextViewTypingAttributesKey] =
        [attributes copy] ?: @{};
}

- (NSSize)textContainerInset
{
    NSString *encoded = NSTextViewState(self)[NSTextViewInsetKey];
    return encoded == nil ? NSZeroSize : NSSizeFromString(encoded);
}

- (void)setTextContainerInset:(NSSize)inset
{
    inset.width = MAX(0.0, inset.width);
    inset.height = MAX(0.0, inset.height);
    NSTextViewState(self)[NSTextViewInsetKey] = NSStringFromSize(inset);
    [self setNeedsDisplay:YES];
}

- (BOOL)isEditable
{
    return [NSTextViewState(self)[NSTextViewEditableKey] boolValue];
}

- (void)setEditable:(BOOL)editable
{
    NSTextViewState(self)[NSTextViewEditableKey] = @(editable);
    [self setNeedsDisplay:YES];
}

- (BOOL)isSelectable
{
    return [NSTextViewState(self)[NSTextViewSelectableKey] boolValue];
}

- (void)setSelectable:(BOOL)selectable
{
    NSTextViewState(self)[NSTextViewSelectableKey] = @(selectable);
    [super setSelectable:selectable];
}

- (BOOL)isRichText
{
    return [NSTextViewState(self)[NSTextViewRichTextKey] boolValue];
}

- (void)setRichText:(BOOL)richText
{
    NSTextViewState(self)[NSTextViewRichTextKey] = @(richText);
    [super setRichText:richText];
}

- (void)didChangeText
{
    [super didChangeText];
}

- (void)insertText:(id)value
{
    if (![value isKindOfClass:[NSString class]] &&
        ![value isKindOfClass:[NSAttributedString class]])
        return;
    if ([value isKindOfClass:[NSAttributedString class]]) {
        [self replaceCharactersInRange:self.selectedRange
                  withAttributedString:value];
        return;
    }
    NSString *string = value;
    NSDictionary *attributes = self.typingAttributes;
    if (self.isRichText && attributes.count != 0) {
        NSAttributedString *styled =
            [[NSAttributedString alloc] initWithString:string attributes:attributes];
        [self replaceCharactersInRange:self.selectedRange
                  withAttributedString:styled];
    } else {
        [self replaceCharactersInRange:self.selectedRange withString:string];
    }
}

- (void)keyDown:(id)event
{
    if (!self.isSelectable)
        return;
    SEL keyCodeSelector = sel_registerName("keyCode");
    if ([event respondsToSelector:keyCodeSelector]) {
        unsigned short keyCode = ((unsigned short (*)(id, SEL))objc_msgSend)(
            event, keyCodeSelector);
        NSRange range = self.selectedRange;
        NSUInteger length = self.string.length;
        if (keyCode == 123 || keyCode == 124 || keyCode == 115 || keyCode == 119) {
            NSUInteger caret = range.length == 0 ? range.location :
                (keyCode == 123 || keyCode == 115 ? range.location : NSMaxRange(range));
            if (keyCode == 123 && caret > 0)
                caret--;
            else if (keyCode == 124 && caret < length)
                caret++;
            else if (keyCode == 115)
                caret = 0;
            else if (keyCode == 119)
                caret = length;
            self.selectedRange = NSMakeRange(caret, 0);
            [self scrollRangeToVisible:self.selectedRange];
            return;
        }
        if (keyCode == 51 || keyCode == 117) {
            if (self.isEditable) {
                if (range.length == 0 && range.location > 0) {
                    range.location--;
                    range.length = 1;
                }
                [self replaceCharactersInRange:range withString:@""];
            }
            return;
        }
    }
    SEL charactersSelector = sel_registerName("characters");
    NSString *characters = [event respondsToSelector:charactersSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(event, charactersSelector) : nil;
    if (characters.length != 0 && self.isEditable) {
        [self insertText:characters];
        return;
    }
    [super keyDown:event];
}

- (void)mouseDown:(id)event
{
    if (!self.isSelectable) {
        [super mouseDown:event];
        return;
    }
    SEL locationSelector = sel_registerName("locationInWindow");
    if ([event respondsToSelector:locationSelector] &&
        [self respondsToSelector:@selector(convertPoint:fromView:)]) {
        NSPoint point = ((NSPoint (*)(id, SEL))objc_msgSend)(event, locationSelector);
        point = [self convertPoint:point fromView:nil];
        NSSize inset = self.textContainerInset;
        NSRect bounds = self.bounds;
        NSAttributedString *content = self.attributedString;
        NSUInteger index = 0;
        CTFramesetterRef framesetter = CTFramesetterCreateWithAttributedString(
            (__bridge CFAttributedStringRef)content);
        if (framesetter != NULL) {
            CGMutablePathRef path = CGPathCreateMutable();
            if (path != NULL) {
                CGRect textRect = CGRectMake(bounds.origin.x + inset.width,
                    bounds.origin.y + inset.height,
                    MAX(0.0, bounds.size.width - 2.0 * inset.width),
                    MAX(0.0, bounds.size.height - 2.0 * inset.height));
                CGPathAddRect(path, NULL, textRect);
                CTFrameRef frame = CTFramesetterCreateFrame(framesetter,
                    CFRangeMake(0, (CFIndex)content.length), path, NULL);
                if (frame != NULL) {
                    CFArrayRef lines = CTFrameGetLines(frame);
                    CFIndex count = CFArrayGetCount(lines);
                    CGPoint *origins = count > 0
                        ? calloc((size_t)count, sizeof(*origins)) : NULL;
                    if (origins != NULL) {
                        CTFrameGetLineOrigins(frame, CFRangeMake(0, count), origins);
                        CGFloat bestDistance = CGFLOAT_MAX;
                        for (CFIndex i = 0; i < count; i++) {
                            CTLineRef line = (CTLineRef)CFArrayGetValueAtIndex(lines, i);
                            CGFloat ascent = 0.0, descent = 0.0;
                            (void)CTLineGetTypographicBounds(line, &ascent, &descent, NULL);
                            CGFloat baseline = textRect.origin.y + origins[i].y;
                            CGFloat distance = point.y < baseline - descent
                                ? baseline - descent - point.y
                                : (point.y > baseline + ascent
                                    ? point.y - baseline - ascent : 0.0);
                            if (distance < bestDistance) {
                                bestDistance = distance;
                                CGFloat x = point.x - textRect.origin.x - origins[i].x;
                                CFIndex candidate = CTLineGetStringIndexForPosition(
                                    line, CGPointMake(x, 0.0));
                                CFRange chars = CTLineGetStringRange(line);
                                if (candidate >= chars.location &&
                                    candidate <= chars.location + chars.length)
                                    index = (NSUInteger)candidate;
                            }
                        }
                        free(origins);
                    }
                    CFRelease(frame);
                }
                CGPathRelease(path);
            }
            CFRelease(framesetter);
        }
        self.selectedRange = NSMakeRange(index, 0);
    } else {
        [super mouseDown:event];
    }
}

- (void)pasteAsPlainText:(id)sender
{
    (void)sender;
    if (self.isEditable)
        [super paste:nil];
}

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];
}

- (void)copy:(id)sender
{
    if (![NSPasteboard respondsToSelector:@selector(generalPasteboard)])
        return;
    [super copy:sender];
}

- (void)cut:(id)sender
{
    if (self.isEditable)
        [super cut:sender];
}

- (void)paste:(id)sender
{
    if (self.isEditable &&
        [NSPasteboard respondsToSelector:@selector(generalPasteboard)])
        [super paste:sender];
}

- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)string
{
    [super replaceCharactersInRange:range withString:string ?: @""];
}

@end
