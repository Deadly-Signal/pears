// SPDX-License-Identifier: MIT
#import <AppKit/NSKeyBindingManager.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <stdint.h>

static char NSKeyBindingSharedKey;
static char NSKeyBindingMonitorKey;
static char NSKeyBindingRepeatKey;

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
    // TODO: Load and cache the dragging-specific binding table.
    return [self sharedKeyBindingManager];
}
+ (id)inputKeyBindingManager
{
    // TODO: Load the input-source-specific binding table.
    return [self sharedKeyBindingManager];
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
    if (self != nil) _dict = [dictionary copy];
    return self;
}
- (NSDictionary *)dictionary { return _dict; }
- (void)setDictionary:(NSDictionary *)dictionary
{
    if (_dict != dictionary) _dict = [dictionary copy];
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
    SEL selector = NSSelectorFromString([command description]);
    if (![client respondsToSelector:selector]) return 0;
    ((void (*)(id, SEL))objc_msgSend)(client, selector);
    return 1;
}
- (void)interpretKeyEvents:(id)events forClient:(id)client
{
    // TODO: Interpret command/argument sequences from AppKit's keybinding tables.
    for (id event in events) {
        if ([event isKindOfClass:[NSEvent class]]) {
            NSString *characters = [(NSEvent *)event characters];
            if (characters.length != 0) [self interpretEventAsText:characters forClient:client];
        }
    }
}
- (void)flushTextForClient:(id)client { (void)client; }
@end
