// SPDX-License-Identifier: MIT
#import <AppKit/NSTextView.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSEvent.h>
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
static NSString * const NSTextViewAnchorKey = @"NSTextViewAnchor";
static NSString * const NSTextViewMarkedRangeKey = @"NSTextViewMarkedRange";
static NSString * const NSTextViewUndoManagerKey = @"NSTextViewUndoManager";
static NSString * const NSTextViewUndoEnabledKey = @"NSTextViewUndoEnabled";
static NSString * const NSTextViewPasteboardPlainType = @"public.utf8-plain-text";
static NSString * const NSTextViewPasteboardRTFType = @"public.rtf";
static NSString * const NSTextViewPasteboardRTFDType = @"com.apple.rtfd";
static NSString * const NSTextViewPasteboardHTMLType = @"public.html";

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

static NSUInteger NSTextViewWordBoundary(NSString *string, NSUInteger index,
                                         BOOL backward)
{
    NSUInteger length = string.length;
    index = MIN(index, length);
    if (backward) {
        while (index > 0 && ([string characterAtIndex:index - 1] == ' ' ||
                             [string characterAtIndex:index - 1] == '\t' ||
                             [string characterAtIndex:index - 1] == '\n'))
            index--;
        while (index > 0 && [string characterAtIndex:index - 1] != ' ' &&
               [string characterAtIndex:index - 1] != '\t' &&
               [string characterAtIndex:index - 1] != '\n')
            index--;
    } else {
        while (index < length && ([string characterAtIndex:index] == ' ' ||
                                  [string characterAtIndex:index] == '\t' ||
                                  [string characterAtIndex:index] == '\n'))
            index++;
        while (index < length && [string characterAtIndex:index] != ' ' &&
               [string characterAtIndex:index] != '\t' &&
               [string characterAtIndex:index] != '\n')
            index++;
    }
    return index;
}

static NSData *NSTextViewDocumentData(NSAttributedString *text, NSRange range,
                                      NSString *type)
{
    SEL selector = sel_registerName("dataFromRange:documentAttributes:error:");
    if (![text respondsToSelector:selector])
        return nil;
    NSDictionary *attributes = @{ @"NSDocumentTypeDocumentAttribute": type };
    NSError *error = nil;
    id result = ((id (*)(id, SEL, NSRange, id, NSError **))objc_msgSend)(
        text, selector, range, attributes, &error);
    return [result isKindOfClass:[NSData class]] ? result : nil;
}

static NSAttributedString *NSTextViewDocumentString(NSData *data, NSString *type)
{
    Class cls = [NSAttributedString class];
    SEL selector = sel_registerName("initWithData:options:documentAttributes:error:");
    if (data == nil || ![cls instancesRespondToSelector:selector])
        return nil;
    NSError *error = nil;
    id result = ((id (*)(id, SEL, id, id, id *, NSError **))objc_msgSend)(
        [cls alloc], selector, data,
        @{ @"NSDocumentTypeDocumentAttribute": type }, NULL, &error);
    return [result isKindOfClass:cls] ? result : nil;
}

static NSUInteger NSTextViewVerticalIndex(NSTextView *view, NSUInteger index,
                                          BOOL down)
{
    NSAttributedString *text = view.attributedString;
    if (text.length == 0)
        return 0;
    NSRect bounds = view.bounds;
    NSSize inset = view.textContainerInset;
    CGRect rect = CGRectMake(bounds.origin.x + inset.width,
        bounds.origin.y + inset.height,
        MAX(1.0, bounds.size.width - 2.0 * inset.width),
        MAX(1.0, bounds.size.height - 2.0 * inset.height));
    CTFramesetterRef framesetter = CTFramesetterCreateWithAttributedString(
        (__bridge CFAttributedStringRef)text);
    if (framesetter == NULL)
        return index;
    CGMutablePathRef path = CGPathCreateMutable();
    if (path == NULL) {
        CFRelease(framesetter);
        return index;
    }
    CGPathAddRect(path, NULL, rect);
    CTFrameRef frame = CTFramesetterCreateFrame(framesetter,
        CFRangeMake(0, (CFIndex)text.length), path, NULL);
    NSUInteger result = index;
    if (frame != NULL) {
        CFArrayRef lines = CTFrameGetLines(frame);
        CFIndex count = CFArrayGetCount(lines);
        CGPoint *origins = count > 0 ? calloc((size_t)count, sizeof(*origins)) : NULL;
        if (origins != NULL) {
            CTFrameGetLineOrigins(frame, CFRangeMake(0, count), origins);
            CFIndex source = -1;
            for (CFIndex i = 0; i < count; i++) {
                CTLineRef line = (CTLineRef)CFArrayGetValueAtIndex(lines, i);
                CFRange range = CTLineGetStringRange(line);
                if ((CFIndex)index >= range.location &&
                    (CFIndex)index <= range.location + range.length) {
                    source = i;
                    break;
                }
            }
            CFIndex target = source + (down ? 1 : -1);
            if (source >= 0 && target >= 0 && target < count) {
                CTLineRef sourceLine = (CTLineRef)CFArrayGetValueAtIndex(lines, source);
                CTLineRef targetLine = (CTLineRef)CFArrayGetValueAtIndex(lines, target);
                CGFloat x = CTLineGetOffsetForStringIndex(sourceLine, (CFIndex)index, NULL);
                CFIndex candidate = CTLineGetStringIndexForPosition(targetLine,
                    CGPointMake(x, 0.0));
                CFRange targetRange = CTLineGetStringRange(targetLine);
                if (candidate >= targetRange.location &&
                    candidate <= targetRange.location + targetRange.length)
                    result = (NSUInteger)candidate;
            }
            free(origins);
        }
        CFRelease(frame);
    }
    CGPathRelease(path);
    CFRelease(framesetter);
    return result;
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
    id manager = NSTextViewState(self)[@"NSTextViewLayoutManager"];
    if (container != nil && [manager respondsToSelector:@selector(addTextContainer:)])
        ((void (*)(id, SEL, id))objc_msgSend)(manager,
            @selector(addTextContainer:), container);
    [self setNeedsDisplay:YES];
}

- (id)textStorage
{
    NSMutableDictionary *state = NSTextViewState(self);
    id storage = state[@"NSTextViewTextStorage"];
    if (storage != nil)
        return storage;
    Class storageClass = NSClassFromString(@"NSTextStorage");
    if (storageClass == Nil || ![storageClass instancesRespondToSelector:
            sel_registerName("initWithString:")])
        return nil;
    storage = ((id (*)(id, SEL, id))objc_msgSend)(
        [storageClass alloc], sel_registerName("initWithString:"), self.string);
    if (storage != nil) {
        state[@"NSTextViewTextStorage"] = storage;
        id manager = [self layoutManager];
        if ([manager respondsToSelector:sel_registerName("setTextStorage:")])
            ((void (*)(id, SEL, id))objc_msgSend)(manager,
                sel_registerName("setTextStorage:"), storage);
    }
    return storage;
}

- (id)layoutManager
{
    NSMutableDictionary *state = NSTextViewState(self);
    id manager = state[@"NSTextViewLayoutManager"];
    if (manager != nil)
        return manager;
    Class managerClass = NSClassFromString(@"NSLayoutManager");
    if (managerClass == Nil || ![managerClass instancesRespondToSelector:@selector(init)])
        return nil;
    manager = [[managerClass alloc] init];
    if (manager == nil)
        return nil;
    state[@"NSTextViewLayoutManager"] = manager;
    id container = self.textContainer;
    if (container != nil && [manager respondsToSelector:@selector(addTextContainer:)])
        ((void (*)(id, SEL, id))objc_msgSend)(manager,
            @selector(addTextContainer:), container);
    id storage = state[@"NSTextViewTextStorage"];
    if (storage != nil && [manager respondsToSelector:sel_registerName("setTextStorage:")])
        ((void (*)(id, SEL, id))objc_msgSend)(manager,
            sel_registerName("setTextStorage:"), storage);
    return manager;
}

- (NSAttributedString *)attributedString
{
    return [super attributedString];
}

- (void)setAttributedString:(NSAttributedString *)value
{
    [super setAttributedString:value];
    id storage = NSTextViewState(self)[@"NSTextViewTextStorage"];
    if (storage != nil && [storage respondsToSelector:
            @selector(replaceCharactersInRange:withAttributedString:)]) {
        NSUInteger length = [storage length];
        ((void (*)(id, SEL, NSRange, id))objc_msgSend)(storage,
            @selector(replaceCharactersInRange:withAttributedString:),
            NSMakeRange(0, length), [super attributedString]);
    }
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

- (id)undoManager
{
    id manager = [super undoManager];
    if (manager != nil)
        return manager;
    NSMutableDictionary *state = NSTextViewState(self);
    manager = state[NSTextViewUndoManagerKey];
    if (manager == nil) {
        Class managerClass = NSClassFromString(@"NSUndoManager");
        if (managerClass != Nil) {
            manager = [[managerClass alloc] init];
            if (manager != nil)
                state[NSTextViewUndoManagerKey] = manager;
        }
    }
    return manager;
}

- (void)_restoreTextViewSnapshot:(NSDictionary *)snapshot
{
    if (![snapshot isKindOfClass:[NSDictionary class]])
        return;
    NSMutableDictionary *inverse = [@{
        @"text": self.attributedString,
        @"selection": NSStringFromRange(self.selectedRange)
    } mutableCopy];
    id manager = self.undoManager;
    SEL registerSelector = sel_registerName("registerUndoWithTarget:selector:object:");
    if (manager != nil && [manager respondsToSelector:registerSelector])
        ((void (*)(id, SEL, id, SEL, id))objc_msgSend)(manager, registerSelector,
            self, @selector(_restoreTextViewSnapshot:), inverse);
    NSAttributedString *text = snapshot[@"text"];
    if ([text isKindOfClass:[NSAttributedString class]])
        [self setAttributedString:text];
    NSString *range = snapshot[@"selection"];
    if ([range isKindOfClass:[NSString class]])
        self.selectedRange = NSRangeFromString(range);
    [self didChangeText];
}

- (void)_registerUndoSnapshot:(NSDictionary *)snapshot
{
    id manager = self.undoManager;
    SEL registerSelector = sel_registerName("registerUndoWithTarget:selector:object:");
    if (manager == nil || ![manager respondsToSelector:registerSelector])
        return;
    ((void (*)(id, SEL, id, SEL, id))objc_msgSend)(manager, registerSelector,
        self, @selector(_restoreTextViewSnapshot:), snapshot);
    SEL actionSelector = sel_registerName("setActionName:");
    if ([manager respondsToSelector:actionSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(manager, actionSelector, @"Edit Text");
}

- (void)undo:(id)sender
{
    (void)sender;
    id manager = self.undoManager;
    if ([manager respondsToSelector:@selector(undo)])
        ((void (*)(id, SEL))objc_msgSend)(manager, @selector(undo));
}

- (void)redo:(id)sender
{
    (void)sender;
    id manager = self.undoManager;
    if ([manager respondsToSelector:@selector(redo)])
        ((void (*)(id, SEL))objc_msgSend)(manager, @selector(redo));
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
        NSEventModifierFlags modifiers = [event respondsToSelector:@selector(modifierFlags)]
            ? ((NSEventModifierFlags (*)(id, SEL))objc_msgSend)(event, @selector(modifierFlags)) : 0;
        BOOL shift = (modifiers & NSEventModifierFlagShift) != 0;
        BOOL option = (modifiers & NSEventModifierFlagOption) != 0;
        BOOL command = (modifiers & NSEventModifierFlagCommand) != 0;
        if (keyCode == 123 || keyCode == 124 || keyCode == 115 || keyCode == 119 ||
            keyCode == 126 || keyCode == 125) {
            NSUInteger caret = range.length == 0 ? range.location :
                (keyCode == 123 || keyCode == 115 ? range.location : NSMaxRange(range));
            if (keyCode == 123 || keyCode == 124) {
                if (command)
                    if (keyCode == 123) {
                        NSUInteger found = [self.string rangeOfString:@"\n"
                            options:NSBackwardsSearch].location;
                        caret = found == NSNotFound || found >= caret ? 0 : found + 1;
                    } else {
                        NSUInteger found = [self.string rangeOfString:@"\n"].location;
                        caret = found == NSNotFound || found < caret ? length : found;
                    }
                else if (option)
                    caret = NSTextViewWordBoundary(self.string, caret, keyCode == 123);
                else if (keyCode == 123 && caret > 0)
                    caret--;
                else if (keyCode == 124 && caret < length)
                    caret++;
            } else if (keyCode == 115 || keyCode == 119) {
                NSString *prefix = [self.string substringToIndex:caret];
                NSUInteger lineStart = [prefix rangeOfString:@"\n"
                    options:NSBackwardsSearch].location;
                NSString *suffix = [self.string substringFromIndex:caret];
                NSUInteger lineEnd = [suffix rangeOfString:@"\n"].location;
                if (lineEnd != NSNotFound) lineEnd += caret;
                if (lineStart == NSNotFound) lineStart = 0; else lineStart++;
                if (lineEnd == NSNotFound) lineEnd = length;
                caret = keyCode == 115 ? lineStart : lineEnd;
            } else {
                NSUInteger visualCaret = NSTextViewVerticalIndex(self, caret,
                    keyCode == 125);
                if (visualCaret != caret) {
                    caret = visualCaret;
                } else {
                NSString *prefix = [self.string substringToIndex:caret];
                NSUInteger start = [prefix rangeOfString:@"\n"
                    options:NSBackwardsSearch].location;
                start = start == NSNotFound ? 0 : start + 1;
                NSUInteger column = caret - start;
                NSString *suffix = [self.string substringFromIndex:caret];
                NSUInteger nextBreak = [suffix rangeOfString:@"\n"].location;
                NSUInteger end = nextBreak == NSNotFound ? length : caret + nextBreak;
                if (keyCode == 126) {
                    if (start != 0) {
                        NSUInteger previousEnd = start - 1;
                        NSString *beforeLine = [self.string substringToIndex:previousEnd];
                        NSUInteger previousStart = [beforeLine rangeOfString:@"\n"
                            options:NSBackwardsSearch].location;
                        previousStart = previousStart == NSNotFound ? 0 : previousStart + 1;
                        caret = previousStart + MIN(column, previousEnd - previousStart);
                    }
                } else if (end < length) {
                    NSUInteger nextStart = end + 1;
                    NSString *afterLine = [self.string substringFromIndex:nextStart];
                    NSUInteger nextEnd = [afterLine rangeOfString:@"\n"].location;
                    if (nextEnd == NSNotFound) nextEnd = afterLine.length;
                    caret = nextStart + MIN(column, nextEnd);
                }
                }
            }
            if (shift) {
                NSUInteger anchor = [NSTextViewState(self)[NSTextViewAnchorKey] unsignedIntegerValue];
                if (NSTextViewState(self)[NSTextViewAnchorKey] == nil)
                    anchor = range.length == 0 ? range.location : range.location;
                self.selectedRange = NSMakeRange(MIN(anchor, caret), (NSUInteger)llabs((long long)caret - (long long)anchor));
            } else {
                NSTextViewState(self)[NSTextViewAnchorKey] = @(caret);
                self.selectedRange = NSMakeRange(caret, 0);
            }
            [self scrollRangeToVisible:self.selectedRange];
            return;
        }
        if (keyCode == 51 || keyCode == 117) {
            if (self.isEditable) {
                if (range.length == 0 && keyCode == 51 && range.location > 0) {
                    NSUInteger start;
                    if (command) {
                        NSString *prefix = [self.string substringToIndex:range.location];
                        NSUInteger newline = [prefix rangeOfString:@"\n"
                            options:NSBackwardsSearch].location;
                        start = newline == NSNotFound ? 0 : newline + 1;
                    } else {
                        start = option ? NSTextViewWordBoundary(self.string,
                            range.location, YES) : range.location - 1;
                    }
                    range = NSMakeRange(start, range.location - start);
                } else if (range.length == 0 && keyCode == 117 && range.location < length) {
                    NSUInteger end;
                    if (command) {
                        NSString *suffix = [self.string substringFromIndex:range.location];
                        NSUInteger newline = [suffix rangeOfString:@"\n"].location;
                        end = newline == NSNotFound ? length : range.location + newline;
                    } else {
                        end = option ? NSTextViewWordBoundary(self.string,
                            range.location, NO) : range.location + 1;
                    }
                    range.length = end - range.location;
                }
                [self replaceCharactersInRange:range withString:@""];
            }
            return;
        }
    }
    SEL charactersSelector = sel_registerName("characters");
    if ([self respondsToSelector:@selector(interpretKeyEvents:)]) {
        ((void (*)(id, SEL, id))objc_msgSend)(self,
            @selector(interpretKeyEvents:), @[ event ]);
        return;
    }
    NSString *characters = [event respondsToSelector:charactersSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(event, charactersSelector) : nil;
    if (characters.length != 0 && self.isEditable) {
        if ([characters isEqualToString:@"\r"])
            characters = @"\n";
        [self insertText:characters];
        return;
    }
    [super keyDown:event];
}

- (void)doCommandBySelector:(SEL)selector
{
    if (selector == @selector(insertNewline:) || selector == @selector(insertLineBreak:)) {
        NSString *text = self.string;
        NSUInteger caret = self.selectedRange.location;
        NSString *prefix = [text substringToIndex:MIN(caret, text.length)];
        NSUInteger lineStart = [prefix rangeOfString:@"\n"
            options:NSBackwardsSearch].location;
        lineStart = lineStart == NSNotFound ? 0 : lineStart + 1;
        NSString *line = [prefix substringFromIndex:lineStart];
        NSUInteger indentLength = 0;
        while (indentLength < line.length &&
               ([line characterAtIndex:indentLength] == ' ' ||
                [line characterAtIndex:indentLength] == '\t'))
            indentLength++;
        NSString *indent = [line substringToIndex:indentLength];
        [self insertText:[@"\n" stringByAppendingString:indent]];
    } else if (selector == @selector(insertTab:)) {
        [self insertText:@"\t"];
    } else if (selector == @selector(deleteBackward:)) {
        NSRange range = self.selectedRange;
        if (range.length == 0 && range.location != 0)
            range = NSMakeRange(range.location - 1, 1);
        [self replaceCharactersInRange:range withString:@""];
    } else if (selector == @selector(deleteForward:)) {
        NSRange range = self.selectedRange;
        if (range.length == 0 && range.location < self.string.length)
            range.length = NSTextViewWordBoundary(self.string, range.location, NO) -
                range.location;
        [self replaceCharactersInRange:range withString:@""];
    } else if (selector == @selector(selectAll:)) {
        [self selectAll:nil];
    } else {
        [super doCommandBySelector:selector];
    }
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
        NSUInteger clicks = [event respondsToSelector:sel_registerName("clickCount")]
            ? ((NSUInteger (*)(id, SEL))objc_msgSend)(event,
                sel_registerName("clickCount")) : 1;
        NSEventModifierFlags modifiers = [event respondsToSelector:@selector(modifierFlags)]
            ? ((NSEventModifierFlags (*)(id, SEL))objc_msgSend)(event,
                @selector(modifierFlags)) : 0;
        if (clicks >= 3) {
            NSString *prefix = [content.string substringToIndex:MIN(index, content.length)];
            NSString *suffix = [content.string substringFromIndex:MIN(index, content.length)];
            NSUInteger before = [prefix rangeOfString:@"\n" options:NSBackwardsSearch].location;
            NSUInteger after = [suffix rangeOfString:@"\n"].location;
            NSUInteger start = before == NSNotFound ? 0 : before + 1;
            NSUInteger end = after == NSNotFound ? content.length : index + after;
            NSTextViewState(self)[NSTextViewAnchorKey] = @(start);
            self.selectedRange = NSMakeRange(start, end - start);
        } else if (clicks == 2) {
            NSUInteger start = NSTextViewWordBoundary(content.string, index, YES);
            NSUInteger end = NSTextViewWordBoundary(content.string, index, NO);
            NSTextViewState(self)[NSTextViewAnchorKey] = @(start);
            self.selectedRange = NSMakeRange(start, end - start);
        } else if ((modifiers & NSEventModifierFlagShift) != 0) {
            NSRange old = self.selectedRange;
            NSUInteger anchor = [NSTextViewState(self)[NSTextViewAnchorKey]
                unsignedIntegerValue];
            if (NSTextViewState(self)[NSTextViewAnchorKey] == nil)
                anchor = old.location;
            self.selectedRange = NSMakeRange(MIN(anchor, index),
                (NSUInteger)llabs((long long)index - (long long)anchor));
        } else {
            NSTextViewState(self)[NSTextViewAnchorKey] = @(index);
            self.selectedRange = NSMakeRange(index, 0);
        }
    } else {
        [super mouseDown:event];
    }
}

- (void)mouseDragged:(id)event
{
    // Reuse CoreText hit testing while preserving the original selection anchor.
    NSUInteger anchor = [NSTextViewState(self)[NSTextViewAnchorKey] unsignedIntegerValue];
    [self mouseDown:event];
    NSUInteger caret = self.selectedRange.location;
    if (self.selectedRange.length != 0)
        caret = NSMaxRange(self.selectedRange);
    self.selectedRange = NSMakeRange(MIN(anchor, caret),
        (NSUInteger)llabs((long long)caret - (long long)anchor));
    NSTextViewState(self)[NSTextViewAnchorKey] = @(anchor);
}

- (void)pasteAsPlainText:(id)sender
{
    (void)sender;
    if (self.isEditable)
        [self _pasteFromPasteboardAsRichText:NO];
}

- (void)pasteAsRichText:(id)sender
{
    (void)sender;
    [self _pasteFromPasteboardAsRichText:YES];
}

- (void)pasteAsQuote:(id)sender
{
    (void)sender;
    if (!self.isEditable)
        return;
    NSString *plain = [[NSPasteboard generalPasteboard]
        stringForType:NSTextViewPasteboardPlainType];
    if (plain == nil)
        return;
    NSMutableArray *lines = [NSMutableArray array];
    NSArray *parts = [plain componentsSeparatedByString:@"\n"];
    for (NSString *line in parts)
        [lines addObject:[@"> " stringByAppendingString:line]];
    [self insertText:[lines componentsJoinedByString:@"\n"]];
}

- (void)_pasteFromPasteboardAsRichText:(BOOL)allowRich
{
    if (!self.isEditable)
        return;
    NSPasteboard *board = [NSPasteboard generalPasteboard];
    NSAttributedString *attributed = nil;
    if (allowRich && self.isRichText) {
        NSArray *types = @[ NSTextViewPasteboardRTFDType,
                            NSTextViewPasteboardRTFType,
                            NSTextViewPasteboardHTMLType ];
        for (NSString *type in types) {
            NSData *data = [board dataForType:type];
            NSString *documentType = [type isEqualToString:NSTextViewPasteboardRTFDType]
                ? @"NSRTFDTextDocumentType"
                : ([type isEqualToString:NSTextViewPasteboardHTMLType]
                    ? @"NSHTMLTextDocumentType" : @"NSRTFTextDocumentType");
            attributed = NSTextViewDocumentString(data, documentType);
            if (attributed != nil)
                break;
        }
    }
    if (attributed != nil) {
        [self replaceCharactersInRange:self.selectedRange
                  withAttributedString:attributed];
        return;
    }
    NSString *plain = [board stringForType:NSTextViewPasteboardPlainType];
    if (plain != nil)
        [self replaceCharactersInRange:self.selectedRange withString:plain];
}

- (void)setMarkedText:(id)value selectedRange:(NSRange)range
{
    [self setMarkedText:value selectedRange:range replacementRange:self.selectedRange];
}

- (void)setMarkedText:(id)value selectedRange:(NSRange)range replacementRange:(NSRange)replacement
{
    if (![value isKindOfClass:[NSString class]] &&
        ![value isKindOfClass:[NSAttributedString class]]) return;
    [self replaceCharactersInRange:replacement withString:
        [value isKindOfClass:[NSString class]] ? value : [value string]];
    NSUInteger start = self.selectedRange.location;
    range.location = MIN(range.location, self.string.length - start);
    range.length = MIN(range.length, self.string.length - start - range.location);
    self.selectedRange = NSMakeRange(start + range.location, range.length);
    NSTextViewState(self)[NSTextViewMarkedRangeKey] =
        NSStringFromRange(NSMakeRange(start, [value length]));
}

- (void)unmarkText
{
    [NSTextViewState(self) removeObjectForKey:NSTextViewMarkedRangeKey];
}

- (BOOL)hasMarkedText
{
    return NSTextViewState(self)[NSTextViewMarkedRangeKey] != nil;
}

- (NSRange)markedRange
{
    NSString *range = NSTextViewState(self)[NSTextViewMarkedRangeKey];
    return range == nil ? NSMakeRange(NSNotFound, 0) : NSRangeFromString(range);
}

- (void)insertText:(id)value replacementRange:(NSRange)range
{
    if (range.location == NSNotFound)
        range = self.selectedRange;
    if (range.location > self.string.length ||
        range.length > self.string.length - range.location)
        return;
    self.selectedRange = range;
    [self insertText:value];
    [self unmarkText];
}

- (id)attributedSubstringForProposedRange:(NSRange)range actualRange:(NSRangePointer)actualRange
{
    NSUInteger length = self.attributedString.length;
    if (range.location > length || range.length > length - range.location) {
        if (actualRange != NULL)
            *actualRange = NSMakeRange(NSNotFound, 0);
        return nil;
    }
    if (actualRange != NULL)
        *actualRange = range;
    return [self.attributedString attributedSubstringFromRange:range];
}

- (NSArray *)validAttributesForMarkedText
{
    return self.isRichText ? [self.typingAttributes allKeys] : @[];
}

- (NSRange)selectedRange
{
    return [super selectedRange];
}

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];
}

- (void)copy:(id)sender
{
    (void)sender;
    NSRange range = self.selectedRange;
    NSAttributedString *content = self.attributedString;
    if (range.length == 0 || range.location > content.length ||
        range.length > content.length - range.location)
        return;
    NSPasteboard *board = [NSPasteboard generalPasteboard];
    [board clearContents];
    [board setString:[content.string substringWithRange:range]
             forType:NSTextViewPasteboardPlainType];
    if (self.isRichText) {
        NSData *rtfd = NSTextViewDocumentData(content, range, @"NSRTFDTextDocumentType");
        NSData *rtf = NSTextViewDocumentData(content, range, @"NSRTFTextDocumentType");
        NSData *html = NSTextViewDocumentData(content, range, @"NSHTMLTextDocumentType");
        if (rtfd != nil) [board setData:rtfd forType:NSTextViewPasteboardRTFDType];
        if (rtf != nil) [board setData:rtf forType:NSTextViewPasteboardRTFType];
        if (html != nil) [board setData:html forType:NSTextViewPasteboardHTMLType];
    }
}

- (void)cut:(id)sender
{
    if (self.isEditable) {
        [self copy:sender];
        [self deleteSelection:sender];
    }
}

- (void)paste:(id)sender
{
    (void)sender;
    [self _pasteFromPasteboardAsRichText:YES];
}

- (void)replaceCharactersInRange:(NSRange)range withString:(NSString *)string
{
    NSDictionary *snapshot = @{
        @"text": self.attributedString,
        @"selection": NSStringFromRange(self.selectedRange)
    };
    [super replaceCharactersInRange:range withString:string ?: @""];
    if (![self.attributedString isEqual:[snapshot objectForKey:@"text"]])
        [self _registerUndoSnapshot:snapshot];
}

- (void)replaceCharactersInRange:(NSRange)range withAttributedString:(NSAttributedString *)string
{
    NSDictionary *snapshot = @{
        @"text": self.attributedString,
        @"selection": NSStringFromRange(self.selectedRange)
    };
    [super replaceCharactersInRange:range withAttributedString:string];
    if (![self.attributedString isEqual:[snapshot objectForKey:@"text"]])
        [self _registerUndoSnapshot:snapshot];
}

- (void)setFont:(NSFont *)font range:(NSRange)range
{
    NSDictionary *snapshot = @{
        @"text": self.attributedString,
        @"selection": NSStringFromRange(self.selectedRange)
    };
    [super setFont:font range:range];
    if (![self.attributedString isEqual:snapshot[@"text"]])
        [self _registerUndoSnapshot:snapshot];
}

- (void)setTextColor:(NSColor *)color range:(NSRange)range
{
    NSDictionary *snapshot = @{
        @"text": self.attributedString,
        @"selection": NSStringFromRange(self.selectedRange)
    };
    [super setTextColor:color range:range];
    if (![self.attributedString isEqual:snapshot[@"text"]])
        [self _registerUndoSnapshot:snapshot];
}

@end
