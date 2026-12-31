// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
#import <Foundation/NSInvocation.h>
#import <string.h>

@implementation NSAccessibilityCustomAction
@synthesize name = _name, target = _target, handler = _handler, selector = _selector;

- (instancetype)initWithName:(NSString *)name handler:(signed char (^)(void))handler
{
    if ((self = [super init])) {
        _name = [name copy];
        _handler = [handler copy];
    }
    return self;
}

- (instancetype)initWithName:(NSString *)name target:(id)target selector:(SEL)selector
{
    if ((self = [super init])) {
        _name = [name copy];
        _target = target;
        _selector = selector;
    }
    return self;
}

- (id)_accessibilityCustomActionIdentifier
{
    return self.name;
}

- (signed char)accessibilityPerformAction
{
    signed char (^block)(void) = self.handler;
    if (block != nil)
        return block() != 0;
    id target = self.target;
    SEL selector = self.selector;
    if (target == nil || selector == NULL || ![target respondsToSelector:selector])
        return 0;
    NSMethodSignature *signature = [target methodSignatureForSelector:selector];
    if (signature == nil || signature.numberOfArguments > 3)
        return 0;
    NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
    invocation.target = target;
    invocation.selector = selector;
    [invocation invoke];
    if (strcmp(signature.methodReturnType, @encode(void)) == 0)
        return 1;
    signed char result = 0;
    if (signature.methodReturnLength == sizeof(result))
        [invocation getReturnValue:&result];
    return result != 0;
}
@end
