// SPDX-License-Identifier: MIT
#import <AppKit/NSUndoTextOperation.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>

static id NSUndoReplaceCaptureText(id storage, NSRange range)
{
    SEL selector = sel_registerName("attributedSubstringFromRange:");
    return storage && [storage respondsToSelector:selector]
        ? ((id (*)(id, SEL, NSRange))objc_msgSend)(storage, selector, range) : nil;
}

static void NSUndoReplaceRegisterInverse(id manager, id operation, id redo)
{
    SEL selector = sel_registerName("prepareWithInvocationTarget:");
    if (![manager respondsToSelector:selector]) return;
    id target = ((id (*)(id, SEL, id))objc_msgSend)(manager, selector, operation);
    selector = sel_registerName("undoRedo:");
    if ([target respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(target, selector, @(![redo boolValue]));
}

@implementation NSUndoReplaceCharacters
- (instancetype)initWithAffectedRange:(NSRange)range textStorage:(id)storage undoManager:(id)manager replacementRange:(NSRange)replacementRange
{
    self = [super initWithAffectedRange:range textStorage:storage undoManager:manager];
    if (self) { _replacementRange = replacementRange; _attributedString = NSUndoReplaceCaptureText(storage, range); }
    return self;
}
- (instancetype)initWithAffectedRange:(NSRange)range layoutManager:(id)layoutManager undoManager:(id)manager replacementRange:(NSRange)replacementRange
{
    self = [super initWithAffectedRange:range layoutManager:layoutManager undoManager:manager];
    if (self) { _replacementRange = replacementRange; _attributedString = NSUndoReplaceCaptureText(_textStorage, range); }
    return self;
}
- (void)undoRedo:(id)redo
{
    (void)redo;
    id storage = _textStorage;
    NSUndoReplaceRegisterInverse(_undoManager, self, redo);
    SEL substring = sel_registerName("attributedSubstringFromRange:");
    id saved = storage && [storage respondsToSelector:substring]
        ? ((id (*)(id, SEL, NSRange))objc_msgSend)(storage, substring, _replacementRange) : nil;
    NSUInteger restoredLength = [_attributedString respondsToSelector:@selector(length)] ? [_attributedString length] : 0;
    SEL selector = sel_registerName("replaceCharactersInRange:withAttributedString:");
    if (storage && _attributedString && [storage respondsToSelector:selector])
        ((void (*)(id, SEL, NSRange, id))objc_msgSend)(storage, selector, _replacementRange, _attributedString);
    else if (storage && _attributedString) {
        selector = sel_registerName("replaceCharactersInRange:withString:");
        if ([storage respondsToSelector:selector])
            ((void (*)(id, SEL, NSRange, id))objc_msgSend)(storage, selector, _replacementRange, [_attributedString string]);
    }
    _attributedString = saved;
    _replacementRange.length = restoredLength;
}
@end
