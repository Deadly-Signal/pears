// SPDX-License-Identifier: MIT
#import <Foundation/NSObject.h>
#import <Foundation/NSOperation.h>
@class NSMutableDictionary, NSURL;
@interface _NSRecentItemsMenuController : NSObject {
@private
    NSMutableDictionary *_recents;
    int _recentsLimit;
    NSMutableDictionary *_orderedPendingRecentDocumentURLsPerKey;
    id _pendingRecentsQueue;
    NSOperationQueue *_backgroundRecentDocumentResolutionQueue;
    NSMutableDictionary *_cachedRecentDocumentInfoPerKey;
    NSOperationQueue *_recentDocumentAccessQueue;
}
@property (retain) NSOperationQueue *recentDocumentAccessQueue;
- (NSUInteger)maximumRecentDocumentCount;
- (void)noteNewRecentDocumentURL:(NSURL *)url;
- (BOOL)validateUserInterfaceItem:(id)item;
@end
