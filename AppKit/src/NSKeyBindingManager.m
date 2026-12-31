// SPDX-License-Identifier: MIT
#import <AppKit/NSKeyBindingManager.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSPathUtilities.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <stdint.h>

static char NSKeyBindingSharedKey;
static char NSKeyBindingMonitorKey;
static char NSKeyBindingDraggingKey;
static char NSKeyBindingInputKey;
static char NSKeyBindingRepeatKey;

static NSDictionary *NSKeyBindingLoadDictionary(NSString *path)
{
    NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfFile:path];
    return [dictionary isKindOfClass:[NSDictionary class]] ? dictionary : nil;
}

static NSDictionary *NSKeyBindingDefaultDictionary(void)
{
    NSString *home = NSHomeDirectory();
    NSString *userPath = [home stringByAppendingPathComponent:
        @"Library/KeyBindings/DefaultKeyBinding.dict"];
    NSDictionary *dictionary = NSKeyBindingLoadDictionary(userPath);
    if (dictionary != nil) return dictionary;
    return NSKeyBindingLoadDictionary(
        @"/System/Library/Frameworks/AppKit.framework/Resources/StandardKeyBinding.dict");
}

static NSString *NSKeyBindingEventKey(NSEvent *event)
{
    NSString *characters = [event charactersIgnoringModifiers];
    if (characters.length == 0) characters = [event characters];
    if (characters.length == 0) return nil;

    NSEventModifierFlags flags = event.modifierFlags &
        NSEventModifierFlagDeviceIndependentFlagsMask;
    NSMutableString *key = [NSMutableString string];
    if (flags & NSEventModifierFlagControl) [key appendString:@"^"];
    if (flags & NSEventModifierFlagOption) [key appendString:@"~"];
    if (flags & NSEventModifierFlagShift) [key appendString:@"$"];
    if (flags & NSEventModifierFlagCommand) [key appendString:@"@"];
    [key appendString:characters];
    return key;
}

@implementation NSKeyBindingManager
+ (id)sharedKeyBindingManager
{
    @synchronized(self) {
        id manager = objc_getAssociatedObject(self, &NSKeyBindingSharedKey);
        if (manager == nil) {
            manager = [[self alloc] initWithDictionary:nil];
            objc_setAssociatedObject(self, &NSKeyBindingSharedKey, manager, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return manager;
    }
}
+ (id)keyBindingManagerForClient:(id)client
{
    if (client != nil && [client respondsToSelector:@selector(keyBindingManager)]) {
        return [client performSelector:@selector(keyBindingManager)];
    }
    return [self sharedKeyBindingManager];
}
+ (id)_keyBindingMonitor { return objc_getAssociatedObject(self, &NSKeyBindingMonitorKey); }
+ (void)_setKeyBindingMonitor:(id)monitor
{
    objc_setAssociatedObject(self, &NSKeyBindingMonitorKey, monitor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
+ (id)draggingKeyBindingManager
{
    @synchronized(self) {
        id manager = objc_getAssociatedObject(self, &NSKeyBindingDraggingKey);
        if (![manager isKindOfClass:[NSKeyBindingManager class]]) {
            manager = [[self alloc] initWithDictionary:NSKeyBindingDefaultDictionary()];
            objc_setAssociatedObject(self, &NSKeyBindingDraggingKey, manager,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return manager;
    }
}
+ (id)inputKeyBindingManager
{
    @synchronized(self) {
        id manager = objc_getAssociatedObject(self, &NSKeyBindingInputKey);
        if (![manager isKindOfClass:[NSKeyBindingManager class]]) {
            manager = [[self alloc] initWithDictionary:NSKeyBindingDefaultDictionary()];
            objc_setAssociatedObject(self, &NSKeyBindingInputKey, manager,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return manager;
    }
}
+ (long long)repeatCount { return [objc_getAssociatedObject(self, &NSKeyBindingRepeatKey) longLongValue]; }
+ (void)setRepeatCountForNextCommand:(long long)value
{
    objc_setAssociatedObject(self, &NSKeyBindingRepeatKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
+ (void)cancel { [self setRepeatCountForNextCommand:0]; }
+ (void)interpretKeyEvents:(id)events sender:(id)sender
{
    [[self sharedKeyBindingManager] interpretKeyEvents:events forClient:sender];
}
- (instancetype)initWithDictionary:(NSDictionary *)dictionary
{
    self = [super init];
    if (self != nil) _dict = [(dictionary ?: NSKeyBindingDefaultDictionary()) copy];
    return self;
}
- (NSDictionary *)dictionary { return _dict; }
- (void)setDictionary:(NSDictionary *)dictionary
{
    if (_dict != dictionary) {
        _dict = [dictionary copy];
        _atomArray = nil;
    }
}
- (void)_setNextKeyBindingManager:(NSKeyBindingManager *)manager { _nextManager = manager; }
- (void)setArgumentBinding:(id)binding { _argBinding = binding; }
- (void)setQuoteBinding:(id)binding { _quoteBinding = binding; }
- (void)_monitorKeyBinding:(unsigned short)binding flags:(unsigned long long)flags
{
    id monitor = [[self class] _keyBindingMonitor];
    SEL selector = @selector(keyBinding:modifierFlags:);
    if (monitor != nil && [monitor respondsToSelector:selector]) {
        void (*invoke)(id, SEL, unsigned short, unsigned long long) =
            (void *)[monitor methodForSelector:selector];
        invoke(monitor, selector, binding, flags);
    }
}
- (void)interpretEventAsText:(id)text forClient:(id)client
{
    if (client != nil && [client respondsToSelector:@selector(insertText:)])
        [client performSelector:@selector(insertText:) withObject:text];
}
- (signed char)interpretEventAsCommand:(id)command forClient:(id)client
{
    if (command == nil || client == nil) return 0;
    if ([command isKindOfClass:[NSArray class]]) {
        signed char handled = 0;
        for (id item in (NSArray *)command)
            handled |= [self interpretEventAsCommand:item forClient:client];
        return handled;
    }
    if (![command isKindOfClass:[NSString class]]) return 0;
    SEL selector = NSSelectorFromString(command);
    if ([client respondsToSelector:@selector(tryToPerform:with:)]) {
        BOOL (*tryAction)(id, SEL, SEL, id) =
            (void *)[client methodForSelector:@selector(tryToPerform:with:)];
        id argument = nil;
        if ([command isEqualToString:@"insertText:"] && _argBinding != nil) {
            argument = _argBinding;
            _argBinding = nil;
        }
        if (tryAction(client, @selector(tryToPerform:with:), selector, argument)) return 1;
    }
    // Never invoke an argument-taking selector with the wrong ABI.
    if ([command rangeOfString:@":"].location != NSNotFound) return 0;
    if (![client respondsToSelector:selector]) return 0;
    ((void (*)(id, SEL))objc_msgSend)(client, selector);
    return 1;
}
- (void)interpretKeyEvents:(id)events forClient:(id)client
{
    for (id event in events) {
        if (![event isKindOfClass:[NSEvent class]] ||
            [(NSEvent *)event type] != NSEventTypeKeyDown) continue;
        NSString *eventKey = NSKeyBindingEventKey((NSEvent *)event);
        if (eventKey == nil) continue;
        NSString *pending = [_atomArray isKindOfClass:[NSString class]] ? _atomArray : @"";
        NSString *key = [pending stringByAppendingString:eventKey];
        id binding = [_dict objectForKey:key];
        if (binding == nil && pending.length != 0) {
            _atomArray = nil;
            key = eventKey;
            binding = [_dict objectForKey:key];
        }
        if (binding != nil) {
            _atomArray = nil;
            [self _monitorKeyBinding:(unsigned short)[(NSEvent *)event keyCode]
                               flags:(unsigned long long)[(NSEvent *)event modifierFlags]];
            if ([self interpretEventAsCommand:binding forClient:client]) continue;
            if ([binding isKindOfClass:[NSString class]]) {
                [self interpretEventAsText:binding forClient:client];
                continue;
            }
        }
        BOOL hasLongerBinding = NO;
        for (id candidate in [_dict allKeys]) {
            if ([candidate isKindOfClass:[NSString class]] &&
                [candidate hasPrefix:key] && [(NSString *)candidate length] > key.length) {
                hasLongerBinding = YES;
                break;
            }
        }
        if (hasLongerBinding) {
            _atomArray = [key copy];
            continue;
        }
        NSString *characters = [(NSEvent *)event characters];
        if (characters.length != 0) [self interpretEventAsText:characters forClient:client];
    }
}
- (void)flushTextForClient:(id)client
{
    if ([_atomArray isKindOfClass:[NSString class]] && [(NSString *)_atomArray length] != 0)
        [self interpretEventAsText:_atomArray forClient:client];
    _atomArray = nil;
}
@end
