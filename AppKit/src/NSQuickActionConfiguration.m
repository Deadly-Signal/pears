// SPDX-License-Identifier: MIT
#import <AppKit/NSQuickActionConfiguration.h>
#import <AppKit/NSQuickAction.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSUserDefaults.h>
#import <objc/message.h>

@implementation _NSQuickActionConfiguration
- (instancetype)init { return [self initWithPresentation:nil]; }
- (instancetype)initWithPresentation:(id)presentation {
    self = [super init];
    if (self) {
        _presentation = presentation;
        _indexByIdentifier = [[NSDictionary alloc] init];
        _activePreferences = [NSMapTable strongToStrongObjectsMapTable];
    }
    return self;
}
- (void)setOrderedQuickActions:(NSArray *)actions {
    NSMutableDictionary *indices = [NSMutableDictionary dictionary];
    NSUInteger index = 0;
    for (id action in ([actions isKindOfClass:[NSArray class]] ? actions : @[])) {
        NSString *identifier = [action respondsToSelector:@selector(identifier)] ? [(_NSQuickAction *)action identifier] : nil;
        if ([identifier isKindOfClass:[NSString class]] && [indices objectForKey:identifier] == nil)
            [indices setObject:@(index) forKey:identifier];
        index++;
    }
    _indexByIdentifier = [indices copy];
}
- (void)setActive:(signed char)active forQuickAction:(id)action {
    NSString *identifier = [action respondsToSelector:@selector(identifier)] ? [action identifier] : nil;
    if (![identifier isKindOfClass:[NSString class]]) return;
    if (active) [_activePreferences setObject:@YES forKey:identifier];
    else [_activePreferences setObject:@NO forKey:identifier];
}
- (void)save
{
    id presentation = _presentation;
    SEL domainSelector = @selector(preferencesDomain);
    SEL orderingSelector = @selector(orderingPreferencesKey);
    SEL activeSelector = @selector(activePreferencesKey);
    if (presentation == nil || ![presentation respondsToSelector:domainSelector] ||
        ![presentation respondsToSelector:orderingSelector] ||
        ![presentation respondsToSelector:activeSelector])
        return;
    NSString *domain = ((id (*)(id, SEL))objc_msgSend)(presentation, domainSelector);
    NSString *orderingKey = ((id (*)(id, SEL))objc_msgSend)(presentation, orderingSelector);
    NSString *activeKey = ((id (*)(id, SEL))objc_msgSend)(presentation, activeSelector);
    if (![domain isKindOfClass:[NSString class]] ||
        ![orderingKey isKindOfClass:[NSString class]] ||
        ![activeKey isKindOfClass:[NSString class]])
        return;
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:domain];
    if (defaults == nil) return;
    if ([_indexByIdentifier count] != 0)
        [defaults setObject:_indexByIdentifier forKey:orderingKey];
    NSMutableDictionary *active = [NSMutableDictionary dictionary];
    for (id key in _activePreferences) {
        id value = [_activePreferences objectForKey:key];
        if (value != nil) [active setObject:value forKey:key];
    }
    if ([active count] != 0)
        [defaults setObject:active forKey:activeKey];
    [defaults synchronize];
}
@end
