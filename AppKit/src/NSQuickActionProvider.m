// SPDX-License-Identifier: MIT
#import <AppKit/NSQuickActionProvider.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSNull.h>
#import <objc/message.h>
#import <AppKit/NSQuickAction.h>
#import <AppKit/NSQuickActionConfiguration.h>

@implementation _NSQuickActionProvider
+ (instancetype)providerWithObserver:(id)observer presentationMode:(id)mode {
    return [[self alloc] initWithObserver:observer presentation:mode];
}
- (instancetype)init { return [self initWithObserver:nil presentation:nil]; }
- (instancetype)initWithObserver:(id)observer presentation:(id)presentation {
    self = [super init];
    if (self) {
        _observer = observer;
        _presentation = presentation;
        NSString *names[] = {
            @"_NSLegacyServiceQuickActionProviderSource",
            @"_NSExtensionQuickActionProviderSource",
            @"_NSShortcutsQuickActionProviderSource"
        };
        for (NSUInteger index = 0; index < 3; index++) {
            Class sourceClass = NSClassFromString(names[index]);
            SEL initializer = @selector(initWithPresentation:);
            if (sourceClass == Nil || ![sourceClass instancesRespondToSelector:initializer])
                continue;
            id source = ((id (*)(id, SEL, id))objc_msgSend)(
                [sourceClass alloc], initializer, presentation);
            if (index == 0) _legacyServiceSource = source;
            else if (index == 1) _extensionSource = source;
            else _shortcutsSource = source;
        }
    }
    return self;
}
- (NSArray *)_actionsFromSource:(id)source
{
    if (source == nil) return @[];
    SEL selectors[] = {@selector(orderedQuickActions), @selector(quickActions), @selector(allQuickActions)};
    for (NSUInteger i = 0; i < sizeof(selectors) / sizeof(selectors[0]); i++) {
        SEL selector = selectors[i];
        if (![source respondsToSelector:selector]) continue;
        id actions = ((id (*)(id, SEL))objc_msgSend)(source, selector);
        if ([actions isKindOfClass:[NSArray class]]) return actions;
        if ([actions isKindOfClass:[NSSet class]]) return [actions allObjects];
    }
    return @[];
}
- (NSArray *)allOrderedQuickActions
{
    NSMutableArray *actions = [NSMutableArray array];
    for (id source in @[_legacyServiceSource ?: [NSNull null],
                        _extensionSource ?: [NSNull null],
                        _shortcutsSource ?: [NSNull null]]) {
        if (source != [NSNull null]) [actions addObjectsFromArray:[self _actionsFromSource:source]];
    }
    return [actions copy];
}
- (NSArray *)activeOrderedQuickActions
{
    NSMutableArray *actions = [NSMutableArray array];
    for (id action in [self allOrderedQuickActions]) {
        if (![action respondsToSelector:@selector(isActive)] ||
            ((BOOL (*)(id, SEL))objc_msgSend)(action, @selector(isActive)))
            [actions addObject:action];
    }
    return [actions copy];
}
- (NSSet *)allQuickActions { return [NSSet setWithArray:[self allOrderedQuickActions]]; }
- (NSSet *)activeQuickActions { return [NSSet setWithArray:[self activeOrderedQuickActions]]; }
- (id)beginConfiguration
{
    if ([[_NSQuickActionConfiguration class] instancesRespondToSelector:@selector(initWithPresentation:)])
        return [[_NSQuickActionConfiguration alloc] initWithPresentation:_presentation];
    return nil;
}
- (void)configurationDidChange:(id)change
{
    if ([_observer respondsToSelector:@selector(quickActionsDidChange)])
        ((void (*)(id, SEL))objc_msgSend)(_observer, @selector(quickActionsDidChange));
    (void)change;
}
- (void)cancel {
    _isObservingSources = 0;
    _isObservingConfiguration = 0;
    _observer = nil;
}
@end
