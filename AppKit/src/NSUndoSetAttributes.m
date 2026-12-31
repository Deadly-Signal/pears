// SPDX-License-Identifier: MIT
#import <AppKit/NSUndoTextOperation.h>
#import <AppKit/NSTextStorage.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSUndoManager.h>
#import <Foundation/NSAttributedString.h>
#import <objc/message.h>

@implementation NSUndoSetAttributes
- (instancetype)initWithAffectedRange:(NSRange)range textStorage:(id)storage undoManager:(id)manager
{
    self = [super initWithAffectedRange:range textStorage:storage undoManager:manager];
    if (self) {
        SEL selector = sel_registerName("attributedSubstringFromRange:");
        if (range.length && [storage respondsToSelector:selector])
            _attributes = ((id (*)(id, SEL, NSRange))objc_msgSend)(storage, selector, range);
    }
    return self;
}
- (void)undoRedo:(id)redo
{
    if (!_textStorage || !_attributes || _affectedRange.location > NSUIntegerMax - _affectedRange.length) return;
    SEL lengthSelector = sel_registerName("length");
    if (![_textStorage respondsToSelector:lengthSelector]) return;
    NSUInteger storageLength = ((NSUInteger (*)(id, SEL))objc_msgSend)(_textStorage, lengthSelector);
    if (_affectedRange.location > storageLength || _affectedRange.length > storageLength - _affectedRange.location) return;
    SEL prepare = sel_registerName("prepareWithInvocationTarget:");
    if ([_undoManager respondsToSelector:prepare]) {
        id target = ((id (*)(id, SEL, id))objc_msgSend)(_undoManager, prepare, self);
        SEL inverse = sel_registerName("undoRedo:");
        if ([target respondsToSelector:inverse])
            ((void (*)(id, SEL, id))objc_msgSend)(target, inverse, @(![redo boolValue]));
    }
    SEL capture = sel_registerName("attributedSubstringFromRange:");
    id saved = [_textStorage respondsToSelector:capture]
        ? ((id (*)(id, SEL, NSRange))objc_msgSend)(_textStorage, capture, _affectedRange) : nil;
    SEL selector = sel_registerName("setAttributes:range:");
    SEL getAttributes = sel_registerName("attributesAtIndex:effectiveRange:");
    NSUInteger end = NSMaxRange(_affectedRange);
    NSUInteger index = 0;
    while (index < [_attributes length]) {
        NSRange run = NSMakeRange(index, 0);
        id attributes = [_attributes respondsToSelector:getAttributes]
            ? ((id (*)(id, SEL, NSUInteger, NSRange *))objc_msgSend)(_attributes, getAttributes, index, &run) : nil;
        if (!run.length || run.location > [_attributes length] ||
            run.length > [_attributes length] - run.location) break;
        NSRange destination = NSMakeRange(_affectedRange.location + run.location, run.length);
        if (destination.location <= end && destination.length <= end - destination.location &&
            [_textStorage respondsToSelector:selector])
            ((void (*)(id, SEL, id, NSRange))objc_msgSend)(_textStorage, selector, attributes, destination);
        index = NSMaxRange(run);
    }
    if (saved) _attributes = saved;
}
@end
