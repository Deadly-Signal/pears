// SPDX-License-Identifier: MIT
#import <AppKit/NSTextView.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSNull.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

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
        CGFloat fraction = self.bounds.size.width > 0.0
            ? point.x / self.bounds.size.width : 0.0;
        NSUInteger length = self.string.length;
        NSUInteger index = (NSUInteger)llround(
            MAX(0.0, MIN(1.0, fraction)) * (double)length);
        self.selectedRange = NSMakeRange(index, 0);
    } else {
        [super mouseDown:event];
    }
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSSize inset = self.textContainerInset;
    NSRect bounds = self.bounds;
    NSRect content = NSMakeRect(bounds.origin.x + inset.width,
        bounds.origin.y + inset.height,
        MAX(0.0, bounds.size.width - inset.width * 2.0),
        MAX(0.0, bounds.size.height - inset.height * 2.0));
    if (!NSEqualRects(content, bounds)) {
        // TODO: Draw into an inset CoreText frame rather than the NSText frame.
    }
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
