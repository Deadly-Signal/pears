// SPDX-License-Identifier: MIT
#import <AppKit/NSRecentItemsMenuController.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSURL.h>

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
    if (url == nil) return;
    NSMutableArray *items = _recents[@"documents"];
    if (items == nil) { items = [NSMutableArray array]; _recents[@"documents"] = items; }
    [items removeObject:url];
    [items insertObject:url atIndex:0];
    NSUInteger limit = self.maximumRecentDocumentCount;
    if (items.count > limit) [items removeObjectsInRange:NSMakeRange(limit, items.count - limit)];
}
- (BOOL)validateUserInterfaceItem:(id)item { (void)item; return YES; }
- (NSString *)recordsKey { return @"documents"; }
- (NSUInteger)_preferredRecentsLimit { return self.maximumRecentDocumentCount; }
// TODO: Integrate LaunchServices/defaults persistence and asynchronous URL
// resolution; local URL ordering and bounded in-memory storage work today.
@end
