// SPDX-License-Identifier: MIT
#import <AppKit/NSTextField.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>
#import "NSTextFieldInput.h"
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <objc/runtime.h>

static char PearsTextFieldInputStateKey;
static NSString * const PearsTextFieldSelectionKey = @"selectedRange";
static NSString * const PearsTextFieldSelectionAnchorKey = @"selectionAnchor";
static NSString * const PearsTextFieldSelectionCaretKey = @"selectionCaret";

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
    NSMutableString *updated = [current mutableCopy];
    [updated replaceCharactersInRange:range withString:replacement];
    self.stringValue = updated;
    self.selectedRange = NSMakeRange(range.location + replacement.length, 0);
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionAnchorKey];
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionCaretKey];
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
    if (keyCode != 123 && keyCode != 124 && keyCode != 115 && keyCode != 119) {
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
