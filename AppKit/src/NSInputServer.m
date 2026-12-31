// SPDX-License-Identifier: MIT
#import <AppKit/NSInputServer.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

@implementation NSInputServer
- (instancetype)initWithDelegate:(id)delegate name:(NSString *)name
{
    self = [super init];
    if (self) { _delegate = delegate; _name = [name copy]; }
    return self;
}
- (BOOL)canBeDisabled { return YES; }
- (BOOL)wantsToDelayTextChangeNotifications { return NO; }
- (BOOL)wantsToHandleMouseEvents { return NO; }
- (BOOL)wantsToInterpretAllKeystrokes { return NO; }
- (void)doCommandBySelector:(SEL)selector client:(id)client
{
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL))objc_msgSend)(client, selector);
}
- (void)insertText:(id)text client:(id)client
{
    SEL selector = sel_registerName("insertText:replacementRange:");
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL, id, NSRange))objc_msgSend)(client, selector, text, NSMakeRange(NSNotFound, 0));
    else if ([client respondsToSelector:@selector(insertText:)])
        ((void (*)(id, SEL, id))objc_msgSend)(client, @selector(insertText:), text);
}
- (void)markedTextAbandoned:(id)client { (void)client; }
- (void)markedTextSelectionChanged:(NSRange)range client:(id)client { (void)range; (void)client; }
- (void)inputClientBecomeActive:(id)client { if ([_delegate respondsToSelector:_cmd]) ((void (*)(id, SEL, id))objc_msgSend)(_delegate, _cmd, client); }
- (void)inputClientResignActive:(id)client { if ([_delegate respondsToSelector:_cmd]) ((void (*)(id, SEL, id))objc_msgSend)(_delegate, _cmd, client); }
- (void)inputClientEnabled:(id)client { if ([_delegate respondsToSelector:_cmd]) ((void (*)(id, SEL, id))objc_msgSend)(_delegate, _cmd, client); }
- (void)inputClientDisabled:(id)client { if ([_delegate respondsToSelector:_cmd]) ((void (*)(id, SEL, id))objc_msgSend)(_delegate, _cmd, client); }
- (void)_inputClientChangedStatus:(id)status inputClient:(id)client { (void)status; (void)client; }
- (void)activeConversationWillChange:(id)sender fromOldConversation:(NSInteger)conversation { (void)sender; (void)conversation; }
- (void)activeConversationChanged:(id)sender toNewConversation:(NSInteger)conversation { (void)sender; (void)conversation; }
- (void)cancelInput:(id)sender conversation:(NSInteger)conversation { (void)sender; (void)conversation; }
- (void)terminate:(id)sender { (void)sender; }
- (void)senderDidBecomeActive:(id)sender { (void)sender; }
- (void)senderDidResignActive:(id)sender { (void)sender; }
- (void)setActivated:(BOOL)activated sender:(id)sender { (void)activated; (void)sender; }
- (BOOL)mouseDownOnCharacterIndex:(NSUInteger)index atCoordinate:(CGPoint)point withModifier:(NSUInteger)modifier client:(id)client { (void)index; (void)point; (void)modifier; (void)client; return NO; }
- (BOOL)mouseDraggedOnCharacterIndex:(NSUInteger)index atCoordinate:(CGPoint)point withModifier:(NSUInteger)modifier client:(id)client { (void)index; (void)point; (void)modifier; (void)client; return NO; }
- (void)mouseUpOnCharacterIndex:(NSUInteger)index atCoordinate:(CGPoint)point withModifier:(NSUInteger)modifier client:(id)client { (void)index; (void)point; (void)modifier; (void)client; }
@end
