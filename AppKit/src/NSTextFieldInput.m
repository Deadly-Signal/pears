// SPDX-License-Identifier: MIT
#import <AppKit/NSTextField.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSText.h>
#import "NSTextFieldInput.h"
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSLocale.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <stdint.h>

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
static NSString * const PearsTextFieldEditingOriginalStringKey = @"editingOriginalString";
static NSString * const PearsTextFieldTranslatorKey = @"inputSourceTranslator";
static NSString * const PearsTextFieldDeadKeyStateKey = @"deadKeyState";
static NSString * const PearsTextFieldKeyboardSourceKey = @"keyboardSource";
static NSString * const PearsStringPasteboardType = @"public.utf8-plain-text";
static NSMapTable *PearsTextFieldEditorOwners;

// Resolve the optional Carbon keyboard-layout bridge dynamically. The types
// below mirror the public UCKeyTranslate ABI without requiring Carbon headers
// in the portable build.
typedef unsigned int PearsUInt32;
typedef unsigned short PearsUInt16;
typedef unsigned int PearsOptionBits;
typedef int PearsOSStatus;
typedef unsigned int PearsUniCharCount;
typedef unsigned short PearsUniChar;
typedef struct { PearsUInt32 size; } PearsUCKeyboardLayout;
typedef PearsOSStatus (*PearsUCKeyTranslateFunction)(
    const PearsUCKeyboardLayout *, PearsUInt16, PearsUInt16, PearsUInt32,
    PearsUInt32, PearsOptionBits, PearsUInt32 *, PearsUniCharCount,
    PearsUniCharCount *, PearsUniChar *);

static void *PearsTextFieldInputCarbonHandle;
static void *PearsTextFieldInputTISHandle;

@interface NSTextField (PearsUndoSupport)
- (void)_restoreTextFieldStringValue:(NSString *)value;
@end

@interface NSText (PearsFieldEditorHost)
- (void)_setFieldEditorHost:(id)host;
@end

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

static id PearsTextFieldEditorOwner(NSText *editor)
{
    @synchronized ([NSTextField class]) {
        return [PearsTextFieldEditorOwners objectForKey:editor];
    }
}

static void PearsTextFieldSetEditorOwner(NSText *editor, NSTextField *owner)
{
    @synchronized ([NSTextField class]) {
        if (PearsTextFieldEditorOwners == nil)
            PearsTextFieldEditorOwners = [NSMapTable weakToWeakObjectsMapTable];
        if (owner == nil)
            [PearsTextFieldEditorOwners removeObjectForKey:editor];
        else
            [PearsTextFieldEditorOwners setObject:owner forKey:editor];
    }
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
    id translator = state[PearsTextFieldTranslatorKey];
    SEL translateSelector = sel_registerName("charactersForKeyEvent:");
    if (translator != nil && [translator respondsToSelector:translateSelector]) {
        id translated = ((id (*)(id, SEL, id))objc_msgSend)(
            translator, translateSelector, event);
        if ([translated isKindOfClass:[NSString class]] && [translated length] != 0)
            return translated;
        return nil;
    }
    // When available, use the active TIS source's Unicode layout data. A
    // missing framework, layout, or translation result falls through to the
    // event's already-translated characters; no layout is guessed.
    if (PearsTextFieldInputTISHandle == NULL) {
        PearsTextFieldInputTISHandle =
            dlopen("/System/Library/Frameworks/Carbon.framework/Frameworks/"
                   "HIToolbox.framework/HIToolbox", RTLD_LAZY | RTLD_LOCAL);
        if (PearsTextFieldInputTISHandle == NULL)
            PearsTextFieldInputTISHandle = RTLD_DEFAULT;
    }
    if (PearsTextFieldInputCarbonHandle == NULL) {
        PearsTextFieldInputCarbonHandle =
            dlopen("/System/Library/Frameworks/Carbon.framework/Carbon",
                   RTLD_LAZY | RTLD_LOCAL);
        if (PearsTextFieldInputCarbonHandle == NULL)
            PearsTextFieldInputCarbonHandle = RTLD_DEFAULT;
    }
    typedef void *(*PearsTISCopyCurrentSource)(void);
    typedef void *(*PearsTISGetProperty)(void *, void *);
    PearsTISCopyCurrentSource copySource = (PearsTISCopyCurrentSource)
        dlsym(PearsTextFieldInputTISHandle, "TISCopyCurrentKeyboardLayoutInputSource");
    PearsTISGetProperty getProperty = (PearsTISGetProperty)
        dlsym(PearsTextFieldInputTISHandle, "TISGetInputSourceProperty");
    PearsUCKeyTranslateFunction translate = (PearsUCKeyTranslateFunction)
        dlsym(PearsTextFieldInputCarbonHandle, "UCKeyTranslate");
    void **layoutProperty = (void **)dlsym(PearsTextFieldInputTISHandle,
                                           "kTISPropertyUnicodeKeyLayoutData");
    if (copySource != NULL && getProperty != NULL && translate != NULL &&
        layoutProperty != NULL && *layoutProperty != NULL) {
        void *source = copySource();
        void *data = source == NULL ? NULL : getProperty(source, *layoutProperty);
        if (data != NULL && CFGetTypeID(data) == CFDataGetTypeID()) {
            const UInt8 *bytes = CFDataGetBytePtr(data);
            CFIndex byteCount = CFDataGetLength(data);
            if (byteCount >= (CFIndex)sizeof(PearsUCKeyboardLayout)) {
                NSMutableDictionary *mutableState = PearsTextFieldInputState(field, YES);
                NSNumber *sourceIdentity = @((uintptr_t)source);
                if (![mutableState[PearsTextFieldKeyboardSourceKey]
                      isEqual:sourceIdentity]) {
                    [mutableState removeObjectForKey:PearsTextFieldDeadKeyStateKey];
                    mutableState[PearsTextFieldKeyboardSourceKey] = sourceIdentity;
                }
                UInt32 deadKeyState = [mutableState[PearsTextFieldDeadKeyStateKey]
                    unsignedIntValue];
                UInt32 modifierState = 0;
                if ((event.modifierFlags & NSEventModifierFlagShift) != 0)
                    modifierState |= 0x0200;
                if ((event.modifierFlags & NSEventModifierFlagCapsLock) != 0)
                    modifierState |= 0x0400;
                if ((event.modifierFlags & NSEventModifierFlagOption) != 0)
                    modifierState |= 0x0800;
                if ((event.modifierFlags & NSEventModifierFlagControl) != 0)
                    modifierState |= 0x1000;
                PearsUniChar chars[8];
                PearsUniCharCount length = 0;
                PearsOSStatus status = translate(
                    (const PearsUCKeyboardLayout *)bytes, event.keyCode, 0,
                    modifierState, 0, 0, &deadKeyState, 8, &length, chars);
                if (status == 0 && length <= sizeof(chars) / sizeof(chars[0])) {
                    mutableState[PearsTextFieldDeadKeyStateKey] = @(deadKeyState);
                    if (length == 0) {
                        if (source != NULL)
                            CFRelease(source);
                        return nil;
                    }
                    NSString *result = [[NSString alloc]
                        initWithCharacters:chars length:length];
                    if (source != NULL)
                        CFRelease(source);
                    return result;
                }
                [mutableState removeObjectForKey:PearsTextFieldDeadKeyStateKey];
            }
        }
        if (source != NULL)
            CFRelease(source);
    }
    NSString *translated = state[PearsTextFieldInputKeyCharactersKey][@(event.keyCode)];
    if (translated == nil)
        translated = state[PearsTextFieldInputCharactersKey];
    if (translated == nil)
        translated = event.characters;
    if ([translated isKindOfClass:[NSString class]])
        return translated.length == 0 ? nil : translated;
    // A missing translation is not a license to infer a US keyboard layout.
    return nil;
}

static void PearsTextFieldInputSyncEditor(NSTextField *field)
{
    NSText *editor = field.fieldEditor;
    if (editor == nil)
        return;
    // Keep the real editor's selection and contents in lockstep without
    // recursively asking it to re-apply the already-accepted field edit.
    editor.string = field.stringValue ?: @"";
    editor.selectedRange = field.selectedRange;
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
    NSText *previous = self.fieldEditor;
    id owner = editor == nil ? nil : PearsTextFieldEditorOwner(editor);
    if (owner != nil && owner != self &&
        [owner respondsToSelector:@selector(setFieldEditor:)])
        ((void (*)(id, SEL, id))objc_msgSend)(owner, @selector(setFieldEditor:), nil);
    if (previous != nil && previous != editor)
        previous.fieldEditor = NO;
    if (previous != nil && previous != editor &&
        [previous respondsToSelector:@selector(_setFieldEditorHost:)])
        [previous _setFieldEditorHost:nil];
    if (previous != nil && previous != editor)
        PearsTextFieldSetEditorOwner(previous, nil);
    if (editor == nil)
        [state removeObjectForKey:PearsTextFieldEditorKey];
    else {
        state[PearsTextFieldEditorKey] = editor;
        PearsTextFieldSetEditorOwner(editor, self);
        editor.fieldEditor = YES;
        editor.editable = self.isEditable;
        editor.selectable = self.isSelectable;
        editor.string = self.stringValue;
        editor.selectedRange = self.selectedRange;
        if ([editor respondsToSelector:@selector(_setFieldEditorHost:)])
            [editor _setFieldEditorHost:self];
    }
}

- (void)setInputSourceTranslator:(id)translator
{
    NSMutableDictionary *state = PearsTextFieldInputState(self, YES);
    if (translator == nil)
        [state removeObjectForKey:PearsTextFieldTranslatorKey];
    else
        state[PearsTextFieldTranslatorKey] = translator;
}

- (BOOL)hasInputSourceTranslator
{
    id translator = PearsTextFieldInputState(self, NO)[PearsTextFieldTranslatorKey];
    return translator != nil &&
        [translator respondsToSelector:sel_registerName("charactersForKeyEvent:")];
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
    if (![self acceptsFirstResponder] || ![self textShouldBeginEditing:self])
        return NO;
    NSMutableDictionary *state = PearsTextFieldInputState(self, YES);
    if (![state[PearsTextFieldEditingKey] boolValue]) {
        state[PearsTextFieldEditingKey] = @YES;
        state[PearsTextFieldEditingOriginalStringKey] = self.stringValue ?: @"";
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
        [state removeObjectForKey:PearsTextFieldEditingOriginalStringKey];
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

- (void)_restoreTextFieldStringValue:(NSString *)value
{
    NSString *current = self.stringValue ?: @"";
    id manager = self.undoManager;
    SEL registerSelector = sel_registerName("registerUndoWithTarget:selector:object:");
    if ([manager respondsToSelector:registerSelector]) {
        ((void (*)(id, SEL, id, SEL, id))objc_msgSend)(
            manager, registerSelector, self,
            @selector(_restoreTextFieldStringValue:), current);
    }
    self.stringValue = value ?: @"";
    self.selectedRange = NSMakeRange(self.stringValue.length, 0);
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldMarkedRangeKey];
    PearsTextFieldInputSyncEditor(self);
    PearsTextFieldInputNotifyChange(self);
}

- (void)copy:(id)sender
{
    (void)sender;
    if (!self.isSelectable)
        return;
    NSRange range = PearsTextFieldInputClampRange(self.selectedRange,
                                                   self.stringValue.length);
    if (range.length == 0)
        return;
    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    [pasteboard clearContents];
    [pasteboard setString:[self.stringValue substringWithRange:range]
                  forType:PearsStringPasteboardType];
}

- (void)cut:(id)sender
{
    if (!self.isEditable || !self.isSelectable)
        return;
    NSRange range = PearsTextFieldInputClampRange(self.selectedRange,
                                                   self.stringValue.length);
    if (range.length == 0)
        return;
    [self copy:sender];
    [self insertText:@""];
}

- (void)paste:(id)sender
{
    (void)sender;
    NSString *value = [[NSPasteboard generalPasteboard]
        stringForType:PearsStringPasteboardType];
    if (value != nil)
        [self insertText:value];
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
    if (!self.isEnabled || !self.isEditable || text == nil)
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
    id undoManager = self.undoManager;
    SEL registerSelector = sel_registerName("registerUndoWithTarget:selector:object:");
    if (![self hasMarkedText] && [undoManager respondsToSelector:registerSelector]) {
        NSString *oldValue = [current copy];
        ((void (*)(id, SEL, id, SEL, id))objc_msgSend)(
            undoManager, registerSelector, self,
            @selector(_restoreTextFieldStringValue:), oldValue);
    }
    NSMutableString *updated = [current mutableCopy];
    [updated replaceCharactersInRange:range withString:replacement];
    self.stringValue = updated;
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldMarkedRangeKey];
    self.selectedRange = NSMakeRange(range.location + replacement.length, 0);
    PearsTextFieldInputSyncEditor(self);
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
    if (!self.isEnabled || !self.isEditable || value == nil)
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
    BOOL continuingComposition = self.hasMarkedText;
    if (!continuingComposition) {
        id undoManager = self.undoManager;
        SEL registerSelector = sel_registerName("registerUndoWithTarget:selector:object:");
        if ([undoManager respondsToSelector:registerSelector])
            ((void (*)(id, SEL, id, SEL, id))objc_msgSend)(
                undoManager, registerSelector, self,
                @selector(_restoreTextFieldStringValue:), [current copy]);
    }
    NSMutableString *updated = [current mutableCopy];
    [updated replaceCharactersInRange:target withString:string];
    self.stringValue = updated;
    NSRange marked = NSMakeRange(target.location, string.length);
    PearsTextFieldInputState(self, YES)[PearsTextFieldMarkedRangeKey] =
        [NSValue valueWithRange:marked];
    NSRange inner = PearsTextFieldInputClampRange(selection, string.length);
    self.selectedRange = NSMakeRange(marked.location + inner.location, inner.length);
    PearsTextFieldInputSyncEditor(self);
    [self markedTextDidChange:nil];
    PearsTextFieldInputNotifyChange(self);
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
    if (!self.isEnabled || !self.isEditable)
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
    id undoManager = self.undoManager;
    SEL registerSelector = sel_registerName("registerUndoWithTarget:selector:object:");
    if (![self hasMarkedText] && [undoManager respondsToSelector:registerSelector]) {
        ((void (*)(id, SEL, id, SEL, id))objc_msgSend)(
            undoManager, registerSelector, self,
            @selector(_restoreTextFieldStringValue:), [current copy]);
    }
    NSMutableString *updated = [current mutableCopy];
    [updated deleteCharactersInRange:range];
    self.stringValue = updated;
    self.selectedRange = NSMakeRange(range.location, 0);
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldMarkedRangeKey];
    PearsTextFieldInputSyncEditor(self);
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionAnchorKey];
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldSelectionCaretKey];
    PearsTextFieldInputNotifyChange(self);
}

- (void)deleteForward:(id)sender
{
    (void)sender;
    if (!self.isEnabled || !self.isEditable)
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
    id undoManager = self.undoManager;
    SEL registerSelector = sel_registerName("registerUndoWithTarget:selector:object:");
    if (![self hasMarkedText] && [undoManager respondsToSelector:registerSelector]) {
        ((void (*)(id, SEL, id, SEL, id))objc_msgSend)(
            undoManager, registerSelector, self,
            @selector(_restoreTextFieldStringValue:), [current copy]);
    }
    NSMutableString *updated = [current mutableCopy];
    [updated deleteCharactersInRange:range];
    self.stringValue = updated;
    self.selectedRange = NSMakeRange(range.location, 0);
    [PearsTextFieldInputState(self, NO) removeObjectForKey:PearsTextFieldMarkedRangeKey];
    PearsTextFieldInputSyncEditor(self);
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
        NSString *original = PearsTextFieldInputState(self, NO)[PearsTextFieldEditingOriginalStringKey];
        if ([original isKindOfClass:[NSString class]]) {
            self.stringValue = original;
            self.selectedRange = NSMakeRange(original.length, 0);
            PearsTextFieldInputSyncEditor(self);
        }
        [self.window makeFirstResponder:nil];
    } else if (PearsTextFieldInputSelectorIs(selector, "copy:")) {
        [self copy:self];
    } else if (PearsTextFieldInputSelectorIs(selector, "cut:")) {
        [self cut:self];
    } else if (PearsTextFieldInputSelectorIs(selector, "paste:")) {
        [self paste:self];
    } else if (PearsTextFieldInputSelectorIs(selector, "undo:") ||
               PearsTextFieldInputSelectorIs(selector, "redo:")) {
        id manager = self.undoManager;
        SEL operation = PearsTextFieldInputSelectorIs(selector, "undo:") ?
            sel_registerName("undo") : sel_registerName("redo");
        if ([manager respondsToSelector:operation])
            ((void (*)(id, SEL))objc_msgSend)(manager, operation);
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
