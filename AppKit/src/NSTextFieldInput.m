// SPDX-License-Identifier: MIT
#import <AppKit/NSTextField.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSText.h>
#import "NSTextFieldInput.h"
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSLocale.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <objc/runtime.h>

@interface NSResponder (PearsTextFieldCommandDispatch)
- (void)doCommandBySelector:(SEL)selector;
@end

static char PearsTextFieldInputStateKey;
static NSString * const PearsTextFieldSelectionKey = @"selectedRange";
static NSString * const PearsTextFieldSelectionAnchorKey = @"selectionAnchor";
static NSString * const PearsTextFieldSelectionCaretKey = @"selectionCaret";
static NSString * const PearsTextFieldMarkedRangeKey = @"markedRange";
static NSString * const PearsTextFieldInputCharactersKey = @"inputCharacters";
static NSString * const PearsTextFieldInputKeyCharactersKey = @"inputKeyCharacters";
static NSString * const PearsTextFieldEditorKey = @"fieldEditor";
static NSString * const PearsTextFieldEditingKey = @"editing";

typedef struct {
    unsigned short keyCode;
    unichar plain;
    unichar shifted;
    BOOL letter;
} PearsTextFieldKeyCharacter;

// The WindowServer event ABI supplies a macOS virtual key code and modifiers,
// but not the active-layout text string. This first input path therefore maps
// the ANSI keyboard positions below; IME and non-US layout text use a real
// field-editor/text-input bridge when that client surface is available.
// TODO: Replace the ANSI fallback with the active input-source translation bridge.
static const PearsTextFieldKeyCharacter PearsTextFieldANSICharacters[] = {
    {0, 'a', 'A', YES}, {1, 's', 'S', YES}, {2, 'd', 'D', YES},
    {3, 'f', 'F', YES}, {4, 'h', 'H', YES}, {5, 'g', 'G', YES},
    {6, 'z', 'Z', YES}, {7, 'x', 'X', YES}, {8, 'c', 'C', YES},
    {9, 'v', 'V', YES}, {11, 'b', 'B', YES}, {12, 'q', 'Q', YES},
    {13, 'w', 'W', YES}, {14, 'e', 'E', YES}, {15, 'r', 'R', YES},
    {16, 'y', 'Y', YES}, {17, 't', 'T', YES}, {18, '1', '!', NO},
    {19, '2', '@', NO}, {20, '3', '#', NO}, {21, '4', '$', NO},
    {22, '6', '^', NO}, {23, '5', '%', NO}, {24, '=', '+', NO},
    {25, '9', '(', NO}, {26, '7', '&', NO}, {27, '-', '_', NO},
    {28, '8', '*', NO}, {29, '0', ')', NO}, {30, ']', '}', NO},
    {31, 'o', 'O', YES}, {32, 'u', 'U', YES}, {33, '[', '{', NO},
    {34, 'i', 'I', YES}, {35, 'p', 'P', YES}, {37, 'l', 'L', YES},
    {38, 'j', 'J', YES}, {39, '\'', '"', NO}, {40, 'k', 'K', YES},
    {41, ';', ':', NO}, {42, '\\', '|', NO}, {43, ',', '<', NO},
    {44, '/', '?', NO}, {45, 'n', 'N', YES}, {46, 'm', 'M', YES},
    {47, '.', '>', NO}, {49, ' ', ' ', NO}, {50, '`', '~', NO},
};

static NSMutableDictionary *PearsTextFieldInputState(NSTextField *field, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(field,
                                                           &PearsTextFieldInputStateKey);
    if (state == nil && create) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(field, &PearsTextFieldInputStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static NSRange PearsTextFieldInputClampRange(NSRange range, NSUInteger length)
{
    NSUInteger location = MIN(range.location, length);
    return NSMakeRange(location, MIN(range.length, length - location));
}

static CTLineRef PearsTextFieldInputCreateLine(NSString *string)
{
    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    if (font == NULL)
        return NULL;
    NSDictionary *attributes = @{
        (__bridge id)kCTFontAttributeName: (__bridge id)font
    };
    NSAttributedString *attributed = [[NSAttributedString alloc]
        initWithString:string ?: @"" attributes:attributes];
    CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attributed);
    CFRelease(font);
    return line;
}

static NSUInteger PearsTextFieldInputPreviousBoundary(NSString *string, NSUInteger index)
{
    if (index == 0)
        return 0;
    return [string rangeOfComposedCharacterSequenceAtIndex:index - 1].location;
}

static NSUInteger PearsTextFieldInputNextBoundary(NSString *string, NSUInteger index)
{
    if (index >= string.length)
        return string.length;
    return NSMaxRange([string rangeOfComposedCharacterSequenceAtIndex:index]);
}

static BOOL PearsTextFieldInputIsWhitespace(NSString *string, NSUInteger index)
{
    if (index >= string.length)
        return NO;
    return [[NSCharacterSet whitespaceAndNewlineCharacterSet]
        characterIsMember:[string characterAtIndex:index]];
}

static NSUInteger PearsTextFieldInputPreviousWordBoundary(NSString *string,
                                                           NSUInteger index)
{
    while (index > 0) {
        NSUInteger previous = PearsTextFieldInputPreviousBoundary(string, index);
        if (!PearsTextFieldInputIsWhitespace(string, previous))
            break;
        index = previous;
    }
    while (index > 0) {
        NSUInteger previous = PearsTextFieldInputPreviousBoundary(string, index);
        if (PearsTextFieldInputIsWhitespace(string, previous))
            break;
        index = previous;
    }
    return index;
}

static NSUInteger PearsTextFieldInputNextWordBoundary(NSString *string,
                                                       NSUInteger index)
{
    while (index < string.length &&
           !PearsTextFieldInputIsWhitespace(string, index))
        index = PearsTextFieldInputNextBoundary(string, index);
    while (index < string.length &&
           PearsTextFieldInputIsWhitespace(string, index))
        index = PearsTextFieldInputNextBoundary(string, index);
    return index;
}

static NSString *PearsTextFieldInputCharactersForEvent(NSTextField *field,
                                                        NSEvent *event)
{
    NSDictionary *state = PearsTextFieldInputState(field, NO);
    NSString *translated = state[PearsTextFieldInputKeyCharactersKey][@(event.keyCode)];
    if (translated == nil)
        translated = state[PearsTextFieldInputCharactersKey];
    if ([translated isKindOfClass:[NSString class]])
        return translated.length == 0 ? nil : translated;
    NSEventModifierFlags modifiers = event.modifierFlags;
    if ((modifiers & (NSEventModifierFlagCommand | NSEventModifierFlagControl |
                      NSEventModifierFlagOption | NSEventModifierFlagFunction)) != 0)
        return nil;

    BOOL shift = (modifiers & NSEventModifierFlagShift) != 0;
    BOOL capsLock = (modifiers & NSEventModifierFlagCapsLock) != 0;
    for (NSUInteger index = 0;
         index < sizeof(PearsTextFieldANSICharacters) /
                     sizeof(PearsTextFieldANSICharacters[0]); index++) {
        const PearsTextFieldKeyCharacter *entry =
            &PearsTextFieldANSICharacters[index];
        if (entry->keyCode != event.keyCode)
            continue;
        unichar character = entry->letter ?
            ((shift != capsLock) ? entry->shifted : entry->plain) :
            (shift ? entry->shifted : entry->plain);
        return [[NSString alloc] initWithCharacters:&character length:1];
    }
    return nil;
}

static void PearsTextFieldInputCommit(NSTextField *field)
{
    if ([field hasMarkedText])
        [field unmarkText];
    NSWindow *window = field.window;
    BOOL resigned = window == nil ? [field resignFirstResponder] :
                                    [window makeFirstResponder:nil];
    if (!resigned)
        return;
}

static void PearsTextFieldInputNotifyChange(NSTextField *field)
{
    NSNotification *notification = [NSNotification
        notificationWithName:NSControlTextDidChangeNotification
                      object:field userInfo:nil];
    [field textDidChange:notification];
}

static NSUInteger PearsTextFieldInputIndexAtEvent(NSTextField *field, NSEvent *event,
                                                  NSString *text)
{
    CTLineRef line = PearsTextFieldInputCreateLine(text);
    NSUInteger index = text.length;
    if (line != NULL) {
        NSPoint point = [field convertPoint:event.locationInWindow fromView:nil];
        double inset = (field.isBordered || field.isBezeled) ? 5.0 : 2.0;
        CFIndex candidate = CTLineGetStringIndexForPosition(
            line, CGPointMake(point.x - field.bounds.origin.x - inset, 0.0));
        if (candidate >= 0)
            index = MIN((NSUInteger)candidate, text.length);
        CFRelease(line);
    }
    return index;
}

static void PearsTextFieldInputMoveCaret(NSTextField *field, unsigned short keyCode,
                                         BOOL extendSelection, BOOL byWord)
{
    NSString *text = field.stringValue;
    NSRange selection = PearsTextFieldInputClampRange(field.selectedRange, text.length);
    NSUInteger anchor = selection.location;
    NSUInteger caret = selection.location;
    NSNumber *storedAnchor = PearsTextFieldInputState(field, NO)[PearsTextFieldSelectionAnchorKey];
    if (extendSelection) {
        if (storedAnchor != nil) {
            anchor = MIN(storedAnchor.unsignedIntegerValue, text.length);
            NSNumber *storedCaret = PearsTextFieldInputState(field, NO)[PearsTextFieldSelectionCaretKey];
            caret = storedCaret == nil ? anchor :
                MIN(storedCaret.unsignedIntegerValue, text.length);
        } else if (selection.length != 0) {
            BOOL movingToStart = keyCode == 123 || keyCode == 115;
            anchor = movingToStart ? NSMaxRange(selection) : selection.location;
            caret = movingToStart ? selection.location : NSMaxRange(selection);
        }
    } else if (selection.length != 0) {
        caret = (keyCode == 123 || keyCode == 115) ? selection.location :
                                                     NSMaxRange(selection);
        anchor = caret;
    }

    if (keyCode == 123)
        caret = byWord ? PearsTextFieldInputPreviousWordBoundary(text, caret) :
                         PearsTextFieldInputPreviousBoundary(text, caret);
    else if (keyCode == 124)
        caret = byWord ? PearsTextFieldInputNextWordBoundary(text, caret) :
                         PearsTextFieldInputNextBoundary(text, caret);
    else if (keyCode == 115)
        caret = 0;
    else if (keyCode == 119)
        caret = text.length;

    if (extendSelection) {
        NSUInteger start = MIN(anchor, caret);
        field.selectedRange = NSMakeRange(start, MAX(anchor, caret) - start);
        PearsTextFieldInputState(field, YES)[PearsTextFieldSelectionAnchorKey] = @(anchor);
        PearsTextFieldInputState(field, NO)[PearsTextFieldSelectionCaretKey] = @(caret);
    } else {
        field.selectedRange = NSMakeRange(caret, 0);
    }
}

static BOOL PearsTextFieldInputSelectorIs(SEL selector, const char *name)
{
    return selector != NULL && sel_isEqual(selector, sel_registerName(name));
}

@implementation NSTextField (PearsInput)

- (NSText *)fieldEditor
{
    id editor = PearsTextFieldInputState(self, NO)[PearsTextFieldEditorKey];
    return editor == [NSNull null] ? nil : editor;
}

- (id)currentEditor
{
    return self.fieldEditor;
}

- (void)setFieldEditor:(NSText *)editor
{
    if (editor != nil && ![editor isKindOfClass:[NSText class]])
        return;
    NSMutableDictionary *state = PearsTextFieldInputState(self, YES);
    NSText *oldEditor = self.fieldEditor;
    if (oldEditor != nil && oldEditor != editor) {
        NSMutableDictionary *oldState = objc_getAssociatedObject(oldEditor,
            &PearsTextFieldInputStateKey);
        [oldState removeObjectForKey:@"fieldEditorOwner"];
    }
    if (editor == nil)
        [state removeObjectForKey:PearsTextFieldEditorKey];
    else {
        state[PearsTextFieldEditorKey] = editor;
        NSMutableDictionary *editorState = objc_getAssociatedObject(editor,
            &PearsTextFieldInputStateKey);
        if (editorState == nil) {
            editorState = [NSMutableDictionary dictionary];
            objc_setAssociatedObject(editor, &PearsTextFieldInputStateKey,
                editorState, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        editorState[@"fieldEditorOwner"] = self;
        editor.fieldEditor = YES;
        editor.editable = self.isEditable;
        editor.selectable = self.isSelectable;
        editor.string = self.stringValue;
        editor.selectedRange = self.selectedRange;
    }
}

- (void)setInputSourceCharacters:(NSString *)characters
{
    NSMutableDictionary *state = PearsTextFieldInputState(self, YES);
    if (characters == nil)
        [state removeObjectForKey:PearsTextFieldInputCharactersKey];
    else
        state[PearsTextFieldInputCharactersKey] = [characters copy];
}

- (void)setInputSourceCharactersForKeyCode:(unsigned short)keyCode
                                 characters:(NSString *)characters
{
    NSMutableDictionary *state = PearsTextFieldInputState(self, YES);
    NSMutableDictionary *byKeyCode = [state[PearsTextFieldInputKeyCharactersKey]
        mutableCopy] ?: [NSMutableDictionary dictionary];
    if (characters == nil)
        [byKeyCode removeObjectForKey:@(keyCode)];
    else
        byKeyCode[@(keyCode)] = [characters copy];
    state[PearsTextFieldInputKeyCharactersKey] = byKeyCode;
}

- (NSRange)selectedRange
{
    NSString *text = self.stringValue;
    NSValue *value = PearsTextFieldInputState(self, NO)[PearsTextFieldSelectionKey];
    return value == nil ? NSMakeRange(text.length, 0) :
        PearsTextFieldInputClampRange(value.rangeValue, text.length);
}

- (void)setSelectedRange:(NSRange)range
{
    NSRange clamped = PearsTextFieldInputClampRange(range, self.stringValue.length);
    PearsTextFieldInputState(self, YES)[PearsTextFieldSelectionKey] =
        [NSValue valueWithRange:clamped];
    NSMutableDictionary *state = PearsTextFieldInputState(self, NO);
    [state removeObjectForKey:PearsTextFieldSelectionAnchorKey];
    [state removeObjectForKey:PearsTextFieldSelectionCaretKey];
    [self setNeedsDisplay:YES];
}

- (BOOL)acceptsFirstResponder
{
    return self.isEnabled && (self.isEditable || self.isSelectable);
}

- (BOOL)becomeFirstResponder
{
    if (![self acceptsFirstResponder])
        return NO;
    NSMutableDictionary *state = PearsTextFieldInputState(self, YES);
    if (![state[PearsTextFieldEditingKey] boolValue]) {
        state[PearsTextFieldEditingKey] = @YES;
        NSNotification *notification = [NSNotification
            notificationWithName:NSControlTextDidBeginEditingNotification
                          object:self userInfo:nil];
        [self textDidBeginEditing:notification];
    }
    [self setNeedsDisplay:YES];
    return YES;
}

- (BOOL)resignFirstResponder
{
    if (![self textShouldEndEditing:self])
        return NO;
    [self unmarkText];
    NSMutableDictionary *state = PearsTextFieldInputState(self, NO);
    if ([state[PearsTextFieldEditingKey] boolValue]) {
        state[PearsTextFieldEditingKey] = @NO;
        NSNotification *notification = [NSNotification
            notificationWithName:NSControlTextDidEndEditingNotification
                          object:self userInfo:nil];
        [self textDidEndEditing:notification];
    }
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionAnchorKey];
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionCaretKey];
    [self setNeedsDisplay:YES];
    return YES;
}

void PearsTextFieldInputSelectText(NSTextField *field, id sender)
{
    (void)sender;
    if (![field acceptsFirstResponder])
        return;
    if (field.window != nil && ![field.window makeFirstResponder:field])
        return;
    field.selectedRange = NSMakeRange(0, field.stringValue.length);
    PearsTextFieldInputState(field, YES)[PearsTextFieldSelectionAnchorKey] = @0;
    PearsTextFieldInputState(field, NO)[PearsTextFieldSelectionCaretKey] =
        @(field.stringValue.length);
}

- (void)insertText:(id)text
{
    if (!self.isEditable || text == nil)
        return;
    NSString *replacement = [text isKindOfClass:[NSAttributedString class]] ?
        [(NSAttributedString *)text string] : text;
    if (![replacement isKindOfClass:[NSString class]])
        return;

    NSString *current = self.stringValue;
    NSRange range = [self hasMarkedText] ? self.markedRange :
        PearsTextFieldInputClampRange(self.selectedRange, current.length);
    if (![self textView:self shouldChangeTextInRange:range replacementString:replacement])
        return;
    if (range.length == 0 && replacement.length == 0)
        return;
    NSMutableString *updated = [current mutableCopy];
    [updated replaceCharactersInRange:range withString:replacement];
    self.stringValue = updated;
    if (self.fieldEditor != nil)
        [self.fieldEditor replaceCharactersInRange:range withString:replacement];
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldMarkedRangeKey];
    self.selectedRange = NSMakeRange(range.location + replacement.length, 0);
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionAnchorKey];
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionCaretKey];
    PearsTextFieldInputNotifyChange(self);
}

- (void)insertText:(id)text replacementRange:(NSRange)replacementRange
{
    if (replacementRange.location != NSNotFound)
        self.selectedRange = PearsTextFieldInputClampRange(replacementRange,
                                                            self.stringValue.length);
    [self insertText:text];
}

- (NSRect)firstRectForCharacterRange:(NSRange)range actualRange:(NSRange *)actualRange
{
    NSString *text = self.stringValue;
    NSRange safeRange = PearsTextFieldInputClampRange(range, text.length);
    if (actualRange != NULL)
        *actualRange = safeRange;
    NSRect bounds = [self drawingRectForBounds:self.bounds];
    CTLineRef line = PearsTextFieldInputCreateLine(text);
    CGFloat offset = 0.0;
    if (line != NULL) {
        offset = CTLineGetOffsetForStringIndex(line, (CFIndex)safeRange.location, NULL);
        CFRelease(line);
    }
    NSRect caret = NSMakeRect(bounds.origin.x + offset, bounds.origin.y, 1.0,
                              bounds.size.height);
    return self.window == nil ? caret : [self.window convertRectToScreen:
        [self convertRect:caret toView:nil]];
}

- (BOOL)hasMarkedText
{
    return PearsTextFieldInputState(self, NO)[PearsTextFieldMarkedRangeKey] != nil;
}

- (NSRange)markedRange
{
    NSValue *value = PearsTextFieldInputState(self, NO)[PearsTextFieldMarkedRangeKey];
    return value == nil ? NSMakeRange(NSNotFound, 0) :
        PearsTextFieldInputClampRange(value.rangeValue, self.stringValue.length);
}

- (void)setMarkedText:(id)value selectedRange:(NSRange)selection
replacementRange:(NSRange)replacement
{
    if (!self.isEditable || value == nil)
        return;
    NSString *string = [value isKindOfClass:[NSAttributedString class]] ?
        [(NSAttributedString *)value string] : value;
    if (![string isKindOfClass:[NSString class]])
        return;
    NSString *current = self.stringValue;
    NSRange target = replacement.location == NSNotFound ?
        (self.hasMarkedText ? self.markedRange : self.selectedRange) :
        PearsTextFieldInputClampRange(replacement, current.length);
    if (![self textView:self shouldChangeTextInRange:target replacementString:string])
        return;
    NSMutableString *updated = [current mutableCopy];
    [updated replaceCharactersInRange:target withString:string];
    self.stringValue = updated;
    if (self.fieldEditor != nil)
        [self.fieldEditor replaceCharactersInRange:target withString:string];
    NSRange marked = NSMakeRange(target.location, string.length);
    PearsTextFieldInputState(self, YES)[PearsTextFieldMarkedRangeKey] =
        [NSValue valueWithRange:marked];
    NSRange inner = PearsTextFieldInputClampRange(selection, string.length);
    self.selectedRange = NSMakeRange(marked.location + inner.location, inner.length);
    [self markedTextDidChange:nil];
}

- (void)unmarkText
{
    if (![self hasMarkedText])
        return;
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldMarkedRangeKey];
    [self markedTextDidChange:nil];
}

- (void)deleteBackward:(id)sender
{
    (void)sender;
    if (!self.isEditable)
        return;
    NSString *current = self.stringValue;
    NSRange range = PearsTextFieldInputClampRange(self.selectedRange, current.length);
    if (range.length == 0 && range.location != 0) {
        NSUInteger start = PearsTextFieldInputPreviousBoundary(current, range.location);
        range = NSMakeRange(start, range.location - start);
    }
    if ([self hasMarkedText])
        range = self.markedRange;
    if (range.length == 0)
        return;
    if (![self textView:self shouldChangeTextInRange:range replacementString:@""])
        return;
    NSMutableString *updated = [current mutableCopy];
    [updated deleteCharactersInRange:range];
    self.stringValue = updated;
    if (self.fieldEditor != nil)
        [self.fieldEditor replaceCharactersInRange:range withString:@""];
    self.selectedRange = NSMakeRange(range.location, 0);
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionAnchorKey];
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionCaretKey];
    PearsTextFieldInputNotifyChange(self);
}

- (void)deleteForward:(id)sender
{
    (void)sender;
    if (!self.isEditable)
        return;
    NSString *current = self.stringValue;
    NSRange range = PearsTextFieldInputClampRange(self.selectedRange, current.length);
    if ([self hasMarkedText])
        range = self.markedRange;
    if (range.length == 0 && range.location < current.length) {
        NSUInteger end = PearsTextFieldInputNextBoundary(current, range.location);
        range.length = end - range.location;
    }
    if (range.length == 0)
        return;
    if (![self textView:self shouldChangeTextInRange:range replacementString:@""])
        return;
    NSMutableString *updated = [current mutableCopy];
    [updated deleteCharactersInRange:range];
    self.stringValue = updated;
    if (self.fieldEditor != nil)
        [self.fieldEditor replaceCharactersInRange:range withString:@""];
    self.selectedRange = NSMakeRange(range.location, 0);
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionAnchorKey];
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionCaretKey];
    PearsTextFieldInputNotifyChange(self);
}

- (void)doCommandBySelector:(SEL)selector
{
    if (![self acceptsFirstResponder] || selector == NULL)
        return;

    id<NSTextFieldDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(control:textView:doCommandBySelector:)] &&
        [delegate control:self textView:self doCommandBySelector:selector])
        return;

    if (PearsTextFieldInputSelectorIs(selector, "selectAll:")) {
        PearsTextFieldInputSelectText(self, self);
    } else if (PearsTextFieldInputSelectorIs(selector, "moveLeft:")) {
        PearsTextFieldInputMoveCaret(self, 123, NO, NO);
    } else if (PearsTextFieldInputSelectorIs(selector, "moveRight:")) {
        PearsTextFieldInputMoveCaret(self, 124, NO, NO);
    } else if (PearsTextFieldInputSelectorIs(selector, "moveToBeginningOfLine:") ||
               PearsTextFieldInputSelectorIs(selector, "moveToBeginningOfDocument:")) {
        PearsTextFieldInputMoveCaret(self, 115, NO, NO);
    } else if (PearsTextFieldInputSelectorIs(selector, "moveToEndOfLine:") ||
               PearsTextFieldInputSelectorIs(selector, "moveToEndOfDocument:")) {
        PearsTextFieldInputMoveCaret(self, 119, NO, NO);
    } else if (PearsTextFieldInputSelectorIs(selector, "moveWordLeft:")) {
        PearsTextFieldInputMoveCaret(self, 123, NO, YES);
    } else if (PearsTextFieldInputSelectorIs(selector, "moveWordRight:")) {
        PearsTextFieldInputMoveCaret(self, 124, NO, YES);
    } else if (PearsTextFieldInputSelectorIs(selector, "moveLeftAndModifySelection:")) {
        PearsTextFieldInputMoveCaret(self, 123, YES, NO);
    } else if (PearsTextFieldInputSelectorIs(selector, "moveRightAndModifySelection:")) {
        PearsTextFieldInputMoveCaret(self, 124, YES, NO);
    } else if (PearsTextFieldInputSelectorIs(selector,
                                             "moveToBeginningOfLineAndModifySelection:") ||
               PearsTextFieldInputSelectorIs(selector,
                                             "moveToBeginningOfDocumentAndModifySelection:")) {
        PearsTextFieldInputMoveCaret(self, 115, YES, NO);
    } else if (PearsTextFieldInputSelectorIs(selector,
                                             "moveToEndOfLineAndModifySelection:") ||
               PearsTextFieldInputSelectorIs(selector,
                                             "moveToEndOfDocumentAndModifySelection:")) {
        PearsTextFieldInputMoveCaret(self, 119, YES, NO);
    } else if (PearsTextFieldInputSelectorIs(selector,
                                             "moveWordLeftAndModifySelection:")) {
        PearsTextFieldInputMoveCaret(self, 123, YES, YES);
    } else if (PearsTextFieldInputSelectorIs(selector,
                                             "moveWordRightAndModifySelection:")) {
        PearsTextFieldInputMoveCaret(self, 124, YES, YES);
    } else if (PearsTextFieldInputSelectorIs(selector, "deleteBackward:")) {
        [self deleteBackward:self];
    } else if (PearsTextFieldInputSelectorIs(selector, "deleteForward:")) {
        [self deleteForward:self];
    } else if (PearsTextFieldInputSelectorIs(selector, "insertNewline:") ||
               PearsTextFieldInputSelectorIs(selector, "insertNewlineIgnoringFieldEditor:")) {
        PearsTextFieldInputCommit(self);
    } else if (PearsTextFieldInputSelectorIs(selector, "insertTab:")) {
        if ([self.window makeFirstResponder:nil])
            [self.window selectNextKeyView:self];
    } else if (PearsTextFieldInputSelectorIs(selector, "insertBacktab:")) {
        if ([self.window makeFirstResponder:nil])
            [self.window selectPreviousKeyView:self];
    } else if (PearsTextFieldInputSelectorIs(selector, "cancelOperation:")) {
        [self unmarkText];
        [self.window makeFirstResponder:nil];
    } else {
        [super doCommandBySelector:selector];
    }
}

- (void)keyDown:(NSEvent *)event
{
    if (![self acceptsFirstResponder]) {
        [super keyDown:event];
        return;
    }

    unsigned short keyCode = event.keyCode;
    BOOL shift = (event.modifierFlags & NSEventModifierFlagShift) != 0;
    BOOL command = (event.modifierFlags & NSEventModifierFlagCommand) != 0;
    if (command && keyCode == 0) {
        [self doCommandBySelector:sel_registerName("selectAll:")];
        return;
    }
    if (keyCode == 51) {
        [self doCommandBySelector:sel_registerName("deleteBackward:")];
        return;
    }
    if (keyCode == 117) {
        [self doCommandBySelector:sel_registerName("deleteForward:")];
        return;
    }
    if (keyCode == 36 || keyCode == 76) {
        [self doCommandBySelector:sel_registerName("insertNewline:")];
        return;
    }
    if (keyCode == 48 &&
        (event.modifierFlags & (NSEventModifierFlagCommand |
                                NSEventModifierFlagControl |
                                NSEventModifierFlagOption)) == 0) {
        [self doCommandBySelector:sel_registerName(shift ? "insertBacktab:" : "insertTab:")];
        return;
    }
    if (keyCode != 123 && keyCode != 124 && keyCode != 115 && keyCode != 119) {
        NSString *characters = PearsTextFieldInputCharactersForEvent(self, event);
        if (characters != nil) {
            if (self.isEditable)
                [self insertText:characters];
            return;
        }
        [super keyDown:event];
        return;
    }
    unsigned short movementKey = keyCode;
    BOOL commandOrControl = (event.modifierFlags & (NSEventModifierFlagCommand |
                                                    NSEventModifierFlagControl)) != 0;
    BOOL byWord = !commandOrControl &&
        (event.modifierFlags & NSEventModifierFlagOption) != 0 &&
        (keyCode == 123 || keyCode == 124);
    if (commandOrControl) {
        movementKey = (keyCode == 123 || keyCode == 115) ? 115 : 119;
    }
    BOOL modifySelection = shift;
    const char *movementCommand = byWord ?
        (movementKey == 123 ?
            (modifySelection ? "moveWordLeftAndModifySelection:" : "moveWordLeft:") :
            (modifySelection ? "moveWordRightAndModifySelection:" : "moveWordRight:")) :
        movementKey == 123 ?
        (modifySelection ? "moveLeftAndModifySelection:" : "moveLeft:") :
        movementKey == 124 ?
        (modifySelection ? "moveRightAndModifySelection:" : "moveRight:") :
        movementKey == 115 ?
        (modifySelection ? "moveToBeginningOfLineAndModifySelection:" :
                           "moveToBeginningOfLine:") :
        (modifySelection ? "moveToEndOfLineAndModifySelection:" : "moveToEndOfLine:");
    [self doCommandBySelector:sel_registerName(movementCommand)];
}

- (void)mouseDown:(NSEvent *)event
{
    if (![self acceptsFirstResponder]) {
        [super mouseDown:event];
        return;
    }
    if (self.window != nil && ![self.window makeFirstResponder:self])
        return;

    NSString *text = self.stringValue;
    NSUInteger index = PearsTextFieldInputIndexAtEvent(self, event, text);
    self.selectedRange = NSMakeRange(index, 0);
    NSMutableDictionary *state = PearsTextFieldInputState(self, YES);
    state[PearsTextFieldSelectionAnchorKey] = @(index);
    state[PearsTextFieldSelectionCaretKey] = @(index);
}

- (void)mouseDragged:(NSEvent *)event
{
    if (!self.isSelectable && !self.isEditable) {
        [super mouseDragged:event];
        return;
    }
    NSString *text = self.stringValue;
    NSUInteger caret = PearsTextFieldInputIndexAtEvent(self, event, text);
    NSNumber *storedAnchor = PearsTextFieldInputState(self, NO)[PearsTextFieldSelectionAnchorKey];
    NSUInteger anchor = storedAnchor == nil ? self.selectedRange.location :
        MIN(storedAnchor.unsignedIntegerValue, text.length);
    NSUInteger start = MIN(anchor, caret);
    self.selectedRange = NSMakeRange(start, MAX(anchor, caret) - start);
    NSMutableDictionary *state = PearsTextFieldInputState(self, YES);
    state[PearsTextFieldSelectionAnchorKey] = @(anchor);
    state[PearsTextFieldSelectionCaretKey] = @(caret);
}

@end
