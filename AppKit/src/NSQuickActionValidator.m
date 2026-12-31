// SPDX-License-Identifier: MIT
#import <AppKit/NSQuickActionValidator.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSSet.h>
#import <objc/message.h>

@implementation _NSQuickActionValidator
+ (instancetype)validatorWithObserver:(id)observer {
    return [[self alloc] initWithObserver:observer];
}
- (instancetype)init { return [self initWithObserver:nil]; }
- (instancetype)initWithObserver:(id)observer {
    self = [super init];
    if (self) {
        _observer = observer;
        _activeValidations = [[NSMutableSet alloc] init];
        _validQuickActions = [[NSMutableSet alloc] init];
        _unvalidatedQuickActions = [[NSSet alloc] init];
    }
    return self;
}
- (id)itemSource { return _itemSource; }
- (void)setItemSource:(id)itemSource {
    _itemSource = itemSource;
    SEL setter = @selector(setItemSource:);
    if ([_autovalidationScheduler respondsToSelector:setter])
        ((void (*)(id, SEL, id))objc_msgSend)(_autovalidationScheduler, setter, itemSource);
}
- (NSSet *)unvalidatedQuickActions { return _unvalidatedQuickActions; }
- (void)setUnvalidatedQuickActions:(NSSet *)actions {
    _unvalidatedQuickActions = [actions copy] ?: [[NSSet alloc] init];
    [_validQuickActions removeAllObjects];
}
- (NSSet *)validQuickActions { return [_validQuickActions copy]; }
- (void)scheduleAutovalidation
{
    Class schedulerClass = NSClassFromString(@"_NSQuickActionAutovalidationScheduler");
    SEL factory = NSSelectorFromString(@"schedulerWithHandler:");
    if (_autovalidationScheduler == nil && schedulerClass != Nil &&
        [schedulerClass respondsToSelector:factory]) {
        _autovalidationScheduler = ((id (*)(id, SEL, id))objc_msgSend)(
            schedulerClass, factory, self);
        SEL setSource = @selector(setItemSource:);
        if ([_autovalidationScheduler respondsToSelector:setSource])
            ((void (*)(id, SEL, id))objc_msgSend)(_autovalidationScheduler, setSource, _itemSource);
    }
    SEL start = @selector(start);
    if ([_autovalidationScheduler respondsToSelector:start]) {
        ((void (*)(id, SEL))objc_msgSend)(_autovalidationScheduler, start);
    }
    [_validQuickActions removeAllObjects];
    id source = _itemSource;
    if (source == nil) return;
    for (id action in _unvalidatedQuickActions) {
        Class validationClass = [action respondsToSelector:@selector(_validationClass)]
            ? ((Class (*)(id, SEL))objc_msgSend)(action, @selector(_validationClass)) : Nil;
        id validator = validationClass != Nil ? [[validationClass alloc] init] : nil;
        SEL selectors[] = {@selector(validateQuickAction:withItemSource:),
                           @selector(validateWithItemSource:),
                           @selector(isValidForItemSource:)};
        BOOL didValidate = NO;
        for (NSUInteger i = 0; i < sizeof(selectors) / sizeof(selectors[0]); i++) {
            SEL selector = selectors[i];
            id target = [validator respondsToSelector:selector] ? validator : action;
            if (![target respondsToSelector:selector]) continue;
            BOOL valid;
            if (i == 0)
                valid = ((BOOL (*)(id, SEL, id, id))objc_msgSend)(target, selector, action, source);
            else
                valid = ((BOOL (*)(id, SEL, id))objc_msgSend)(target, selector, source);
            if (valid) [_validQuickActions addObject:action];
            didValidate = YES;
            break;
        }
        if (!didValidate && validationClass == Nil && [action respondsToSelector:@selector(needsItemSource)] &&
            !((BOOL (*)(id, SEL))objc_msgSend)(action, @selector(needsItemSource)))
            [_validQuickActions addObject:action];
    }
    if ([_observer respondsToSelector:@selector(validQuickActionsDidChange)])
        ((void (*)(id, SEL))objc_msgSend)(_observer, @selector(validQuickActionsDidChange));
}
- (void)cancel {
    SEL cancel = @selector(cancel);
    if ([_autovalidationScheduler respondsToSelector:cancel])
        ((void (*)(id, SEL))objc_msgSend)(_autovalidationScheduler, cancel);
    _autovalidationScheduler = nil;
    [_activeValidations removeAllObjects];
    [_validQuickActions removeAllObjects];
    _itemSource = nil;
}
@end
