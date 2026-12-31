// SPDX-License-Identifier: MIT
#import <AppKit/NSUndoTextOperation.h>
#import <Foundation/NSArray.h>
#import <objc/message.h>

@implementation NSUndoTextOperation
- (instancetype)initWithAffectedRange:(NSRange)range textStorage:(id)storage undoManager:(id)manager
{
    self = [super init];
    if (self) { _affectedRange = range; _textStorage = storage; _undoManager = manager; }
    return self;
}
- (instancetype)initWithAffectedRange:(NSRange)range layoutManager:(id)manager undoManager:(id)undoManager
{
    SEL selector = sel_registerName("textStorage");
    id storage = [manager respondsToSelector:selector] ? ((id (*)(id, SEL))objc_msgSend)(manager, selector) : nil;
    return [self initWithAffectedRange:range textStorage:storage undoManager:undoManager];
}
- (NSRange)affectedRange { return _affectedRange; }
- (void)setAffectedRange:(NSRange)range { _affectedRange = range; }
- (id)undoManager { return _undoManager; }
- (void)setUndoManager:(id)manager { _undoManager = manager; }
- (id)firstTextViewForTextStorage:(id)storage
{
    SEL selector = sel_registerName("layoutManagers");
    id managers = [storage respondsToSelector:selector] ? ((id (*)(id, SEL))objc_msgSend)(storage, selector) : nil;
    if (![managers respondsToSelector:@selector(count)] || [(NSArray *)managers count] == 0) return nil;
    id layout = [managers objectAtIndex:0];
    selector = sel_registerName("textContainers");
    id containers = [layout respondsToSelector:selector] ? ((id (*)(id, SEL))objc_msgSend)(layout, selector) : nil;
    if (![containers respondsToSelector:@selector(count)] || [(NSArray *)containers count] == 0) return nil;
    id container = [containers objectAtIndex:0];
    selector = sel_registerName("textView");
    return [container respondsToSelector:selector] ? ((id (*)(id, SEL))objc_msgSend)(container, selector) : nil;
}
- (BOOL)isSupportingCoalescing { return NO; }
- (void)undoRedo:(id)redo
{
    (void)redo;
    // TODO: Register the inverse operation with NSUndoManager in the base path.
}
@end
