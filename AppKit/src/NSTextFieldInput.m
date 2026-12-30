// SPDX-License-Identifier: MIT
#import <AppKit/NSTextField.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>
#import "NSTextFieldInput.h"
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNotificationCenter.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <objc/runtime.h>

static char PearsTextFieldInputStateKey;
static NSString * const PearsTextFieldSelectionKey = @"selectedRange";
static NSString * const PearsTextFieldSelectionAnchorKey = @"selectionAnchor";
static NSString * const PearsTextFieldSelectionCaretKey = @"selectionCaret";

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

static NSString *PearsTextFieldInputCharactersForEvent(NSEvent *event)
{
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
    NSWindow *window = field.window;
    BOOL resigned = window == nil ? [field resignFirstResponder] :
                                    [window makeFirstResponder:nil];
    if (!resigned)
        return;

    NSNotification *notification = [NSNotification
        notificationWithName:NSControlTextDidEndEditingNotification
                      object:field userInfo:nil];
    [field textDidEndEditing:notification];
    (void)[field sendAction:field.action to:field.target];
}

static void PearsTextFieldInputNotifyChange(NSTextField *field)
{
    NSNotification *notification = [NSNotification
        notificationWithName:NSControlTextDidChangeNotification
                      object:field userInfo:nil];
    id<NSTextFieldDelegate> delegate = field.delegate;
    if ([delegate respondsToSelector:@selector(controlTextDidChange:)])
        [delegate controlTextDidChange:notification];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSControlTextDidChangeNotification object:field];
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

@implementation NSTextField (PearsInput)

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
    [self setNeedsDisplay:YES];
    return YES;
}

- (BOOL)resignFirstResponder
{
    id<NSTextFieldDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(control:textShouldEndEditing:)] &&
        ![delegate control:self textShouldEndEditing:self])
        return NO;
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
    NSRange range = PearsTextFieldInputClampRange(self.selectedRange, current.length);
    if (range.length == 0 && replacement.length == 0)
        return;
    NSMutableString *updated = [current mutableCopy];
    [updated replaceCharactersInRange:range withString:replacement];
    self.stringValue = updated;
    self.selectedRange = NSMakeRange(range.location + replacement.length, 0);
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionAnchorKey];
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionCaretKey];
    PearsTextFieldInputNotifyChange(self);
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
    if (range.length == 0)
        return;
    NSMutableString *updated = [current mutableCopy];
    [updated deleteCharactersInRange:range];
    self.stringValue = updated;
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
    if (range.length == 0 && range.location < current.length) {
        NSUInteger end = PearsTextFieldInputNextBoundary(current, range.location);
        range.length = end - range.location;
    }
    if (range.length == 0)
        return;
    NSMutableString *updated = [current mutableCopy];
    [updated deleteCharactersInRange:range];
    self.stringValue = updated;
    self.selectedRange = NSMakeRange(range.location, 0);
    PearsTextFieldInputNotifyChange(self);
}

- (void)keyDown:(NSEvent *)event
{
    if (![self acceptsFirstResponder]) {
        [super keyDown:event];
        return;
    }

    NSString *text = self.stringValue;
    NSRange selection = PearsTextFieldInputClampRange(self.selectedRange, text.length);
    unsigned short keyCode = event.keyCode;
    BOOL shift = (event.modifierFlags & NSEventModifierFlagShift) != 0;
    BOOL command = (event.modifierFlags & NSEventModifierFlagCommand) != 0;
    if (command && keyCode == 0) {
        [self selectText:event];
        return;
    }
    if (keyCode == 51) {
        [self deleteBackward:event];
        return;
    }
    if (keyCode == 117) {
        [self deleteForward:event];
        return;
    }
    if (keyCode == 36 || keyCode == 76) {
        PearsTextFieldInputCommit(self);
        return;
    }
    if (keyCode != 123 && keyCode != 124 && keyCode != 115 && keyCode != 119) {
        NSString *characters = PearsTextFieldInputCharactersForEvent(event);
        if (characters != nil) {
            if (self.isEditable)
                [self insertText:characters];
            return;
        }
        [super keyDown:event];
        return;
    }

    NSUInteger anchor = selection.location;
    NSUInteger caret = selection.location;
    NSNumber *storedAnchor = PearsTextFieldInputState(self, NO)[PearsTextFieldSelectionAnchorKey];
    if (shift) {
        if (storedAnchor != nil) {
            anchor = MIN(storedAnchor.unsignedIntegerValue, text.length);
            NSNumber *storedCaret = PearsTextFieldInputState(self, NO)[PearsTextFieldSelectionCaretKey];
            caret = storedCaret == nil ? anchor :
                MIN(storedCaret.unsignedIntegerValue, text.length);
        } else if (selection.length != 0) {
            BOOL movingToStart = keyCode == 123 || keyCode == 115;
            anchor = movingToStart ? NSMaxRange(selection) : selection.location;
            caret = movingToStart ? selection.location : NSMaxRange(selection);
        }
    } else if (selection.length != 0) {
        caret = (keyCode == 123 || keyCode == 115) ? selection.location : NSMaxRange(selection);
        anchor = caret;
    }

    if (keyCode == 123)
        caret = PearsTextFieldInputPreviousBoundary(text, caret);
    else if (keyCode == 124)
        caret = PearsTextFieldInputNextBoundary(text, caret);
    else if (keyCode == 115)
        caret = 0;
    else if (keyCode == 119)
        caret = text.length;

    if (shift) {
        NSUInteger start = MIN(anchor, caret);
        self.selectedRange = NSMakeRange(start, MAX(anchor, caret) - start);
        PearsTextFieldInputState(self, YES)[PearsTextFieldSelectionAnchorKey] = @(anchor);
        PearsTextFieldInputState(self, NO)[PearsTextFieldSelectionCaretKey] = @(caret);
    } else {
        self.selectedRange = NSMakeRange(caret, 0);
    }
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
