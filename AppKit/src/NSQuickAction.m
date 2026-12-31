// SPDX-License-Identifier: MIT
#import <AppKit/NSQuickAction.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@implementation _NSQuickAction
- (instancetype)init { return [self initForPresentation:nil identifier:nil]; }
- (instancetype)initForPresentation:(id)presentation identifier:(NSString *)identifier {
    self = [super init];
    if (self) { _presentation = presentation; _identifier = [identifier copy]; }
    return self;
}
- (NSString *)identifier { return _identifier; }
- (id)_presentation { return _presentation; }
// TODO: Resolve localized titles from the real extension/service presentation.
- (NSString *)title { return nil; }
- (NSString *)alternateTitle { return nil; }
- (id)_bundleURL { return nil; }
- (long long)type { return 0; }
- (signed char)canRevealInFinder { return 0; }
- (signed char)canMoveToTrash { return 0; }
- (signed char)canRevealInShortcuts { return 0; }
- (signed char)hasIcon { return 0; }
- (signed char)hasColor { return 0; }
- (signed char)needsItemSource { return 1; }
- (signed char)hasAlternate { return 0; }
- (void)performWithItemSource:(id)source { [self performWithItemSource:source alternate:0]; }
// TODO: Route invocation through the installed legacy, extension, or Shortcuts source.
- (void)performWithItemSource:(id)source alternate:(signed char)alternate {
    (void)source; (void)alternate;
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

