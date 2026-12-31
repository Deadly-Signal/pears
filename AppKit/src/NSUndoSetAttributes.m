// SPDX-License-Identifier: MIT
#import <AppKit/NSUndoTextOperation.h>
#import <AppKit/NSTextStorage.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSUndoManager.h>
#import <objc/message.h>

@implementation NSUndoSetAttributes
- (instancetype)initWithAffectedRange:(NSRange)range textStorage:(id)storage undoManager:(id)manager
{
    self = [super initWithAffectedRange:range textStorage:storage undoManager:manager];
    if (self) {
        SEL selector = sel_registerName("attributesAtIndex:effectiveRange:");
        if (range.length && [storage respondsToSelector:selector]) {
            NSRange effective = range;
            _attributes = ((id (*)(id, SEL, NSUInteger, NSRange *))objc_msgSend)(storage, selector, range.location, &effective);
            // TODO: Preserve each distinct attribute run rather than the first run only.
        }
    }
    return self;
}
- (void)undoRedo:(id)redo
{
    SEL prepare = sel_registerName("prepareWithInvocationTarget:");
    if ([_undoManager respondsToSelector:prepare]) {
        id target = ((id (*)(id, SEL, id))objc_msgSend)(_undoManager, prepare, self);
        SEL inverse = sel_registerName("undoRedo:");
        if ([target respondsToSelector:inverse])
            ((void (*)(id, SEL, id))objc_msgSend)(target, inverse, @(![redo boolValue]));
    }
    SEL selector = sel_registerName("setAttributes:range:");
    if (_textStorage && _attributes && [_textStorage respondsToSelector:selector])
        ((void (*)(id, SEL, id, NSRange))objc_msgSend)(_textStorage, selector, _attributes, _affectedRange);
}
@end
