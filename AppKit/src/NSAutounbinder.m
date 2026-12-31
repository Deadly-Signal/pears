// SPDX-License-Identifier: MIT
#import <AppKit/NSAutounbinder.h>
#import <Foundation/NSInvocation.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>
#import <stdlib.h>
#import <string.h>

@implementation NSAutounbinder
- (instancetype)initWithBindingTarget:(id)target
{
    if (self != nil) {
        _bindingTarget = target;
        _bindingsToThisObject = [[NSMutableArray alloc] init];
        _observancesOfThisObject = [[NSMutableArray alloc] init];
    }
    return self;
}
- (id)bindingTarget { return _bindingTarget; }
- (id)_autounbinder { return self; }
- (NSMethodSignature *)methodSignatureForSelector:(SEL)selector
{
    return [_bindingTarget methodSignatureForSelector:selector];
}
- (void)forwardInvocation:(NSInvocation *)invocation
{
    id target = _bindingTarget;
    if (target != nil && [target respondsToSelector:invocation.selector])
        [invocation invokeWithTarget:target];
    else {
        NSUInteger length = invocation.methodSignature.methodReturnLength;
        if (length != 0) {
            void *zero = calloc(1, length);
            if (zero != NULL) {
                [invocation setReturnValue:zero];
                free(zero);
            }
        }
    }
}
- (void)addBinding:(id)binding fromObject:(id)object
{
    [self addBinding:binding fromObject:object isWeak:NO];
}
- (void)addBinding:(id)binding fromObject:(id)object isWeak:(BOOL)weak
{
    // TODO: Maintain binding/observance records and remove them when the target dies.
    (void)object;
    (void)weak;
    if (binding != nil)
        [_bindingsToThisObject addObject:binding];
    _isRecordingBindings = YES;
}
- (void)removeBinding:(id)binding fromObject:(id)object
{
    (void)object;
    if (binding != nil)
        [_bindingsToThisObject removeObject:binding];
}
- (void)retainBindingTargetAndUnbind
{
    _isRetainingBindingTarget = YES;
    _isRecordingBindings = NO;
}
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %p target=%@>",
        NSStringFromClass([self class]), self, _bindingTarget];
}
@end
