// SPDX-License-Identifier: MIT
#import <AppKit/NSRecentItemsMenuController.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSURL.h>
#import <objc/message.h>

@implementation _NSRecentItemsMenuController
- (instancetype)init {
    if ((self = [super init])) {
        _recents = [NSMutableDictionary dictionary];
        _orderedPendingRecentDocumentURLsPerKey = [NSMutableDictionary dictionary];
        _cachedRecentDocumentInfoPerKey = [NSMutableDictionary dictionary];
        _recentsLimit = 10;
        _recentDocumentAccessQueue = [NSOperationQueue new];
        _recentDocumentAccessQueue.maxConcurrentOperationCount = 1;
    }
    return self;
}
- (NSOperationQueue *)recentDocumentAccessQueue { return _recentDocumentAccessQueue; }
- (void)setRecentDocumentAccessQueue:(NSOperationQueue *)queue { _recentDocumentAccessQueue = queue; }
- (NSUInteger)maximumRecentDocumentCount { return _recentsLimit > 0 ? (NSUInteger)_recentsLimit : 0; }
- (void)noteNewRecentDocumentURL:(NSURL *)url {
    if (![url isKindOfClass:[NSURL class]] || url.absoluteString.length == 0)
        return;
    NSMutableArray *items = _recents[@"documents"];
    if (items == nil) { items = [NSMutableArray array]; _recents[@"documents"] = items; }
    [items removeObject:url];
    [items insertObject:url atIndex:0];
    NSMutableArray *pending = _orderedPendingRecentDocumentURLsPerKey[@"documents"];
    if (pending == nil) {
        pending = [NSMutableArray array];
        _orderedPendingRecentDocumentURLsPerKey[@"documents"] = pending;
    }
    [pending removeObject:url];
    [pending insertObject:url atIndex:0];
    NSUInteger limit = self.maximumRecentDocumentCount;
    if (items.count > limit) [items removeObjectsInRange:NSMakeRange(limit, items.count - limit)];
    if (pending.count > limit)
        [pending removeObjectsInRange:NSMakeRange(limit, pending.count - limit)];
}
- (BOOL)validateUserInterfaceItem:(id)item {
    if (item == nil) return NO;
    SEL enabledSelector = @selector(isEnabled);
    return ![item respondsToSelector:enabledSelector] ||
        ((BOOL (*)(id, SEL))objc_msgSend)(item, enabledSelector);
}
- (NSString *)recordsKey { return @"documents"; }
- (NSUInteger)_preferredRecentsLimit { return self.maximumRecentDocumentCount; }
// TODO: Persist recents and resolve display metadata after the
// LaunchServices/defaults interfaces and metadata result contract are exposed.
@end
