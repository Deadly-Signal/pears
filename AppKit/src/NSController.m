// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

@implementation NSController
// TODO: Surface editor-provided NSError details after Foundation's editor protocol is available.
- (BOOL)isEditing
{
    return _bindingsControllerFlags._isEditing;
}
- (void)objectDidBeginEditing:(id)editor
{
    if (editor == nil)
        return;
    NSMutableArray *editors = _editors;
    if (editors == nil) {
        editors = [NSMutableArray array];
        _editors = editors;
    }
    if (![editors containsObject:editor])
        [editors addObject:editor];
    _bindingsControllerFlags._isEditing = 1;
}
- (void)objectDidEndEditing:(id)editor
{
    if (editor != nil)
        [_editors removeObjectIdenticalTo:editor];
    if (_editors.count == 0) {
        _bindingsControllerFlags._isEditing = 0;
    }
}
- (BOOL)commitEditing
{
    for (id editor in [_editors copy]) {
        SEL selector = sel_registerName("commitEditing");
        if ([editor respondsToSelector:selector] &&
            !((BOOL (*)(id, SEL))objc_msgSend)(editor, selector))
            return NO;
    }
    _bindingsControllerFlags._isEditing = 0;
    [_editors removeAllObjects];
    return YES;
}
- (BOOL)commitEditingAndReturnError:(NSError **)error
{
    if (error != NULL)
        *error = nil;
    SEL errorSelector = sel_registerName("commitEditingAndReturnError:");
    SEL commitSelector = sel_registerName("commitEditing");
    for (id editor in [_editors copy]) {
        if ([editor respondsToSelector:errorSelector]) {
            NSError *editorError = nil;
            BOOL committed = ((BOOL (*)(id, SEL, NSError **))objc_msgSend)(
                editor, errorSelector, &editorError);
            if (!committed) {
                if (error != NULL)
                    *error = editorError;
                return NO;
            }
        } else if ([editor respondsToSelector:commitSelector] &&
                   !((BOOL (*)(id, SEL))objc_msgSend)(editor, commitSelector)) {
            return NO;
        }
    }
    _bindingsControllerFlags._isEditing = 0;
    [_editors removeAllObjects];
    return YES;
}
- (void)discardEditing
{
    for (id editor in [_editors copy]) {
        SEL selector = sel_registerName("discardEditing");
        if ([editor respondsToSelector:selector])
            ((void (*)(id, SEL))objc_msgSend)(editor, selector);
    }
    [_editors removeAllObjects];
    _bindingsControllerFlags._isEditing = 0;
}
- (BOOL)alwaysPresentsApplicationModalAlerts
{
    return _bindingsControllerFlags._alwaysPresentsApplicationModalAlerts;
}
- (void)setAlwaysPresentsApplicationModalAlerts:(BOOL)value
{
    _bindingsControllerFlags._alwaysPresentsApplicationModalAlerts = value;
}
- (void)commitEditingWithDelegate:(id)delegate didCommitSelector:(SEL)selector
                      contextInfo:(void *)contextInfo
{
    BOOL committed = [self commitEditing];
    if (delegate != nil && selector != NULL && [delegate respondsToSelector:selector])
        ((void (*)(id, SEL, id, BOOL, void *))objc_msgSend)(
            delegate, selector, self, committed, contextInfo);
}
@end
