// SPDX-License-Identifier: MIT
#import <AppKit/NSTextInputContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSTextInputContextStateKey;
static NSTextInputContext *NSTextInputContextCurrent;

static NSMutableDictionary *NSTextInputContextState(id object, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(
        object, &NSTextInputContextStateKey);
    if (state == nil && create) {
        state = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(object, &NSTextInputContextStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSTextInputContext

+ (instancetype)currentInputContext
{
    return NSTextInputContextCurrent;
}

+ (instancetype)inputContextWithClient:(id)client
{
    return [[self alloc] initWithClient:client];
}

- (instancetype)initWithClient:(id)client
{
    self = [super init];
    if (self != nil) {
        _client = client;
        tiSelectedTextRange = NSMakeRange(0, 0);
        NSTextInputContextState(self, YES)[@"markedRange"] =
            NSStringFromRange(NSMakeRange(NSNotFound, 0));
        if (NSTextInputContextCurrent == nil)
            NSTextInputContextCurrent = self;
    }
    return self;
}

- (void)dealloc
{
    if (NSTextInputContextCurrent == self)
        NSTextInputContextCurrent = nil;
}

- (id)client { return _client; }

- (NSRange)selectedRange
{
    SEL selector = sel_registerName("selectedRange");
    if ([_client respondsToSelector:selector])
        return ((NSRange (*)(id, SEL))objc_msgSend)(_client, selector);
    return tiSelectedTextRange;
}

- (NSRange)markedRange
{
    NSString *value = NSTextInputContextState(self, NO)[@"markedRange"];
    return value == nil ? NSMakeRange(NSNotFound, 0) : NSRangeFromString(value);
}

- (BOOL)hasMarkedText { return self.markedRange.location != NSNotFound; }

- (NSArray *)validAttributesForMarkedText
{
    SEL selector = sel_registerName("validAttributesForMarkedText");
    if ([_client respondsToSelector:selector])
        return ((id (*)(id, SEL))objc_msgSend)(_client, selector);
    return @[];
}

- (void)setMarkedText:(id)text
         selectedRange:(NSRange)range
       replacementRange:(NSRange)replacement
{
    SEL selector = sel_registerName(
        "setMarkedText:selectedRange:replacementRange:");
    if ([_client respondsToSelector:selector]) {
        ((void (*)(id, SEL, id, NSRange, NSRange))objc_msgSend)(
            _client, selector, text, range, replacement);
        NSUInteger length = [text respondsToSelector:@selector(length)]
            ? ((NSUInteger (*)(id, SEL))objc_msgSend)(text, @selector(length))
            : 0;
        NSTextInputContextState(self, YES)[@"markedRange"] =
            NSStringFromRange(NSMakeRange(replacement.location == NSNotFound
                ? self.selectedRange.location : replacement.location, length));
    }
}

- (void)unmarkText
{
    SEL selector = sel_registerName("unmarkText");
    if ([_client respondsToSelector:selector])
        ((void (*)(id, SEL))objc_msgSend)(_client, selector);
    NSTextInputContextState(self, YES)[@"markedRange"] =
        NSStringFromRange(NSMakeRange(NSNotFound, 0));
}

- (BOOL)acceptKeyInput:(id)event
{
    return [self handleEvent:event];
}

- (BOOL)handleEvent:(id)event
{
    SEL charsSelector = sel_registerName("characters");
    id characters = [event respondsToSelector:charsSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(event, charsSelector) : nil;
    if (characters == nil || _client == nil)
        return NO;
    SEL selector = sel_registerName("insertText:replacementRange:");
    if ([_client respondsToSelector:selector]) {
        ((void (*)(id, SEL, id, NSRange))objc_msgSend)(
            _client, selector, characters, NSMakeRange(NSNotFound, 0));
        return YES;
    }
    selector = sel_registerName("insertText:");
    if ([_client respondsToSelector:selector]) {
        ((void (*)(id, SEL, id))objc_msgSend)(_client, selector, characters);
        return YES;
    }
    return NO;
}

- (void)updateKeyboardInputSource
{
    // TODO: Resolve and activate an input source when the platform backend exists.
}

- (void)invalidateCharacterCoordinates
{
    SEL selector = sel_registerName("invalidateCharacterCoordinates");
    if ([_client respondsToSelector:selector])
        ((void (*)(id, SEL))objc_msgSend)(_client, selector);
}

@end
