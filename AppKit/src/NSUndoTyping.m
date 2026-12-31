// SPDX-License-Identifier: MIT
#import <AppKit/NSUndoTextOperation.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>

static id NSUndoCaptureText(id storage, NSRange range)
{
    SEL lengthSelector = sel_registerName("length");
    SEL selector = sel_registerName("attributedSubstringFromRange:");
    if (storage && [storage respondsToSelector:selector] && [storage respondsToSelector:lengthSelector]) {
        NSUInteger length = ((NSUInteger (*)(id, SEL))objc_msgSend)(storage, lengthSelector);
        if (range.location > length || range.length > length - range.location) return nil;
        return ((id (*)(id, SEL, NSRange))objc_msgSend)(storage, selector, range);
    }
    return nil;
}

static void NSUndoTypingRegisterInverse(id manager, id operation, id redo)
{
    SEL selector = sel_registerName("prepareWithInvocationTarget:");
    if (![manager respondsToSelector:selector]) return;
    id target = ((id (*)(id, SEL, id))objc_msgSend)(manager, selector, operation);
    selector = sel_registerName("undoRedo:");
    if ([target respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(target, selector, @(![redo boolValue]));
}

@implementation NSUndoTyping
- (instancetype)initWithAffectedRange:(NSRange)range textStorage:(id)storage undoManager:(id)manager replacementRange:(NSRange)replacementRange
{
    self = [super initWithAffectedRange:range textStorage:storage undoManager:manager];
    if (self) {
        _replacementRange = replacementRange;
        _attributedString = NSUndoCaptureText(storage, range);
    }
    return self;
}
- (instancetype)initWithAffectedRange:(NSRange)range layoutManager:(id)layoutManager undoManager:(id)manager replacementRange:(NSRange)replacementRange
{
    self = [super initWithAffectedRange:range layoutManager:layoutManager undoManager:manager];
    if (self) {
        _replacementRange = replacementRange;
        _attributedString = NSUndoCaptureText(_textStorage, range);
    }
    return self;
}
- (void)undoRedo:(id)redo
{
    id storage = _textStorage;
    if (!storage) return;
    SEL lengthSelector = sel_registerName("length");
    if (![storage respondsToSelector:lengthSelector]) return;
    NSUInteger storageLength = ((NSUInteger (*)(id, SEL))objc_msgSend)(storage, lengthSelector);
    if (_replacementRange.location > storageLength ||
        _replacementRange.length > storageLength - _replacementRange.location) return;
    NSUndoTypingRegisterInverse(_undoManager, self, redo);
    SEL stringSelector = sel_registerName("attributedSubstringFromRange:");
    id saved = [storage respondsToSelector:stringSelector] ? ((id (*)(id, SEL, NSRange))objc_msgSend)(storage, stringSelector, _replacementRange) : nil;
    NSUInteger restoredLength = [_attributedString respondsToSelector:@selector(length)] ? [_attributedString length] : 0;
    SEL replace = sel_registerName("replaceCharactersInRange:withAttributedString:");
    if ([storage respondsToSelector:replace] && _attributedString) {
        ((void (*)(id, SEL, NSRange, id))objc_msgSend)(storage, replace, _replacementRange, _attributedString);
        _attributedString = saved;
        _replacementRange.length = restoredLength;
    } else {
        replace = sel_registerName("replaceCharactersInRange:withString:");
        if ([storage respondsToSelector:replace] && _attributedString)
            ((void (*)(id, SEL, NSRange, id))objc_msgSend)(storage, replace, _replacementRange, [_attributedString string]);
    }
    (void)redo;
}
- (BOOL)isSupportingCoalescing { return YES; }
- (BOOL)coalesceAffectedRange:(NSRange)range replacementRange:(NSRange)replacementRange selectedRange:(NSRange)selectedRange text:(id)text
{
    (void)text;
    if (range.location > NSUIntegerMax - range.length || replacementRange.location > NSUIntegerMax - replacementRange.length) return NO;
    if (NSMaxRange(_replacementRange) != replacementRange.location || NSMaxRange(_affectedRange) != range.location) return NO;
    if (range.length > NSUIntegerMax - _affectedRange.length ||
        replacementRange.length > NSUIntegerMax - _replacementRange.length) return NO;
    _affectedRange.length += range.length;
    _replacementRange.length += replacementRange.length;
    return selectedRange.location == NSMaxRange(_replacementRange) || selectedRange.location == replacementRange.location;
}
@end
