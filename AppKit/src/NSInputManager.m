// SPDX-License-Identifier: MIT
#import <AppKit/NSInputManager.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSInputManagerStateKey;
static NSInputManager *NSCurrentInputManager;
static char NSInputManagerActivatedKey;

static id NSInputManagerState(id object, BOOL create)
{
    id state = objc_getAssociatedObject(object, &NSInputManagerStateKey);
    if (state == nil && create) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(object, &NSInputManagerStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSInputManager
+ (id)currentInputManager { return NSCurrentInputManager; }
+ (void)setCurrentInputManager:(id)manager { NSCurrentInputManager = manager; }
+ (void)cycleToNextInputLanguage:(id)sender { (void)sender; }
+ (void)cycleToNextInputServerInLanguage:(id)sender { (void)sender; }
+ (void)installInputManagerMenu:(id)menu { (void)menu; }
+ (BOOL)worksWhenModal { return YES; }
- (instancetype)initWithName:(NSString *)name host:(NSString *)host
{
    self = [super init];
    if (self) { _trueName = [name copy]; _hostName = [host copy]; _currentClient = nil; }
    return self;
}
- (BOOL)isEnabled { return YES; }
- (NSString *)language { return _language; }
- (NSString *)localizedInputManagerName { return _visibleName ?: _trueName; }
- (NSImage *)image { return _image; }
- (id)bundleObject { return _bundleObj; }
- (id)server { return _server; }
- (id)_currentClient { return _currentClient; }
- (id)_keyBindingManager { return _keybindings; }
- (NSString *)_trueName { return _trueName; }
- (void)_setCurrentClient:(id)client { _currentClient = client; }
- (BOOL)_setActivationState:(BOOL)state
{
    objc_setAssociatedObject(self, &NSInputManagerActivatedKey, @(state ? 1 : 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!state) [self unmarkText];
    SEL selector = sel_registerName("setActivated:sender:");
    if ([_server respondsToSelector:selector])
        ((void (*)(id, SEL, BOOL, id))objc_msgSend)(_server, selector, state, self);
    return YES;
}
- (BOOL)_isActivated { return [objc_getAssociatedObject(self, &NSInputManagerActivatedKey) boolValue]; }
- (void)_activateServer { [self _setActivationState:YES]; }
- (void)_loadBundle { if (_bundleObj == nil) return; }
- (void)_loadKeyboardBindings { if (_keybindings == nil) return; }
- (BOOL)_validateBundleSecurity { return _bundleObj != nil; }
- (void)_senderIsInvalid:(id)sender { if (sender == _currentClient) _currentClient = nil; }
- (void)_terminate { [self _setActivationState:NO]; _server = nil; }
- (void)activateInputManagerFromMenu:(id)sender { (void)sender; [self _activateServer]; }
- (void)doCommandBySelector:(SEL)selector { [self doCommandBySelector:selector client:_currentClient]; }
- (void)doCommandBySelector:(SEL)selector client:(id)client
{
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL))objc_msgSend)(client, selector);
}
- (id)attributedSubstringFromRange:(NSRange)range { (void)range; return nil; }
- (NSUInteger)characterIndexForPoint:(CGPoint)point { (void)point; return NSNotFound; }
- (NSInteger)conversationIdentifier { return 0; }
- (CGRect)firstRectForCharacterRange:(NSRange)range { (void)range; return CGRectZero; }
- (void)getMarkedText:(id *)text selectedRange:(NSRange *)range
{
    if (text) *text = NSInputManagerState(self, NO)[@"markedText"];
    if (range) *range = NSInputManagerState(self, NO)[@"selectedRange"]
        ? NSRangeFromString(NSInputManagerState(self, NO)[@"selectedRange"])
        : NSMakeRange(0, 0);
}
- (BOOL)hasMarkedText { return NSInputManagerState(self, NO)[@"markedText"] != nil; }
- (NSRange)selectedRange
{
    NSString *stored = NSInputManagerState(self, NO)[@"selectedRange"];
    return stored ? NSRangeFromString(stored) : NSMakeRange(0, 0);
}
- (NSArray *)validAttributesForMarkedText { return @[]; }
- (BOOL)handleMouseEvent:(id)event { (void)event; return NO; }
- (NSRange)markedRange
{
    return self.hasMarkedText ? NSMakeRange(0, [[NSInputManagerState(self, NO)[@"markedText"] description] length])
                              : NSMakeRange(NSNotFound, 0);
}
- (void)insertText:(id)text { [self insertText:text replacementRange:NSMakeRange(NSNotFound, 0)]; }
- (void)insertText:(id)text replacementRange:(NSRange)range
{
    id client = _currentClient;
    SEL selector = sel_registerName("insertText:replacementRange:");
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL, id, NSRange))objc_msgSend)(client, selector, text, range);
    else if ([client respondsToSelector:@selector(insertText:)])
        ((void (*)(id, SEL, id))objc_msgSend)(client, @selector(insertText:), text);
}
- (void)insertText:(id)text client:(id)client
{
    id previous = _currentClient;
    _currentClient = client;
    [self insertText:text];
    _currentClient = previous;
}
- (void)markedTextAbandoned:(id)sender { (void)sender; [self unmarkText]; }
- (void)markedTextSelectionChanged:(NSRange)range client:(id)client
{
    (void)range;
    (void)client;
}
- (void)setMarkedText:(id)text selectedRange:(NSRange)range
{
    [self setMarkedText:text selectionRange:range replacementRange:NSMakeRange(NSNotFound, 0)];
}
- (void)setMarkedText:(id)text selectionRange:(NSRange)range replacementRange:(NSRange)replacement
{
    NSMutableDictionary *state = NSInputManagerState(self, YES);
    if (text) state[@"markedText"] = text;
    else [state removeObjectForKey:@"markedText"];
    state[@"selectedRange"] = NSStringFromRange(range);
    id client = _currentClient;
    SEL selector = sel_registerName("setMarkedText:selectedRange:replacementRange:");
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL, id, NSRange, NSRange))objc_msgSend)(client, selector, text, range, replacement);
}
- (void)unmarkText
{
    [NSInputManagerState(self, YES) removeObjectForKey:@"markedText"];
    id client = _currentClient;
    if ([client respondsToSelector:@selector(unmarkText)])
        ((void (*)(id, SEL))objc_msgSend)(client, @selector(unmarkText));
}
@end
