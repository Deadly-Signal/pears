// SPDX-License-Identifier: MIT
#import <AppKit/NSQuickAction.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSDictionary.h>
#import <objc/message.h>

@implementation _NSQuickAction
- (instancetype)init { return [self initForPresentation:nil identifier:nil]; }
- (instancetype)initForPresentation:(id)presentation identifier:(NSString *)identifier {
    self = [super init];
    if (self) { _presentation = presentation; _identifier = [identifier copy]; }
    return self;
}
- (NSString *)identifier { return _identifier; }
- (id)_presentation { return _presentation; }
- (id)_presentationValueForSelector:(SEL)selector
{
    id presentation = _presentation;
    if (presentation == nil || ![presentation respondsToSelector:selector])
        return nil;
    return ((id (*)(id, SEL))objc_msgSend)(presentation, selector);
}
- (NSString *)title
{
    NSDictionary *attributes = [self _presentationValueForSelector:@selector(matchingExtensionAttributes)];
    NSString *key = [self _presentationValueForSelector:@selector(titleExtensionAttributeKey)];
    id title = [attributes isKindOfClass:[NSDictionary class]] && [key isKindOfClass:[NSString class]]
        ? [attributes objectForKey:key] : nil;
    return [title isKindOfClass:[NSString class]] ? title : _identifier;
}
- (NSString *)alternateTitle
{
    NSDictionary *attributes = [self _presentationValueForSelector:@selector(matchingExtensionAttributes)];
    NSString *key = [self _presentationValueForSelector:NSSelectorFromString(@"alternateTitleExtensionAttributeKey")];
    id title = [attributes isKindOfClass:[NSDictionary class]] && [key isKindOfClass:[NSString class]]
        ? [attributes objectForKey:key] : nil;
    if (![title isKindOfClass:[NSString class]] && [attributes isKindOfClass:[NSDictionary class]])
        title = [attributes objectForKey:@"alternateTitle"];
    return [title isKindOfClass:[NSString class]] ? title : nil;
}
- (id)_bundleURL
{
    return [self _presentationValueForSelector:@selector(bundleURL)];
}
- (long long)type { return 0; }
- (signed char)canRevealInFinder { return 0; }
- (signed char)canMoveToTrash { return 0; }
- (signed char)canRevealInShortcuts { return 0; }
- (signed char)hasIcon { return 0; }
- (signed char)hasColor { return 0; }
- (signed char)needsItemSource { return 1; }
- (signed char)hasAlternate { return 0; }
- (void)performWithItemSource:(id)source { [self performWithItemSource:source alternate:0]; }
- (void)performWithItemSource:(id)source alternate:(signed char)alternate {
    SEL selectors[] = {
        @selector(performQuickAction:alternate:),
        @selector(performQuickAction:),
        @selector(performQuickActionWithIdentifier:alternate:itemSource:),
        @selector(performQuickActionWithIdentifier:itemSource:),
        @selector(performActionWithIdentifier:itemSource:)
    };
    for (NSUInteger i = 0; i < sizeof(selectors) / sizeof(selectors[0]); i++) {
        SEL selector = selectors[i];
        if (![source respondsToSelector:selector]) continue;
        if (i == 0)
            ((void (*)(id, SEL, id, signed char))objc_msgSend)(source, selector, self, alternate);
        else if (i == 1)
            ((void (*)(id, SEL, id))objc_msgSend)(source, selector, self);
        else if (i == 2)
            ((void (*)(id, SEL, id, signed char, id))objc_msgSend)(source, selector, _identifier, alternate, source);
        else
            ((void (*)(id, SEL, id, id))objc_msgSend)(source, selector, _identifier, source);
        return;
    }
}
- (signed char)moveToTrashAndReturnError:(id *)error {
    if (error != NULL) *error = nil;
    return 0;
}
- (signed char)revealInFinderAndReturnError:(id *)error {
    if (error != NULL) *error = nil;
    return 0;
}
- (signed char)revealInShortcutsAndReturnError:(id *)error {
    if (error != NULL) *error = nil;
    return 0;
}
- (void)loadIconOnQueue:(id)queue completionHandler:(void (^)(id))handler {
    [self loadIconOnQueue:queue alternate:0 completionHandler:handler];
}
- (void)loadIconOnQueue:(id)queue alternate:(signed char)alternate completionHandler:(void (^)(id))handler {
    (void)queue; (void)alternate; if (handler != nil) handler(nil);
}
- (void)loadISIconOnQueue:(id)queue completionHandler:(void (^)(id))handler {
    [self loadISIconOnQueue:queue alternate:0 completionHandler:handler];
}
- (void)loadISIconOnQueue:(id)queue alternate:(signed char)alternate completionHandler:(void (^)(id))handler {
    [self loadIconOnQueue:queue alternate:alternate completionHandler:handler];
}
- (void)loadTouchBarIconOnQueue:(id)queue completionHandler:(void (^)(id))handler {
    [self loadIconOnQueue:queue completionHandler:handler];
}
- (void)loadColorOnQueue:(id)queue completionHandler:(void (^)(id))handler {
    (void)queue; if (handler != nil) handler(nil);
}
@end

