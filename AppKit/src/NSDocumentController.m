// SPDX-License-Identifier: MIT
#import <AppKit/NSDocumentController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSUserDefaults.h>
#import <AppKit/NSDocument.h>
#import <objc/runtime.h>

static char PearsDocumentControllerDocumentsKey;
static char PearsDocumentControllerRecentURLsKey;
static char PearsDocumentControllerLockKey;
static NSDocumentController *PearsSharedDocumentController;

static NSRecursiveLock *PearsDocumentControllerLock(NSDocumentController *controller)
{
    NSRecursiveLock *lock = objc_getAssociatedObject(controller,
                                                      &PearsDocumentControllerLockKey);
    if (lock == nil) {
        @synchronized(controller) {
            lock = objc_getAssociatedObject(controller, &PearsDocumentControllerLockKey);
            if (lock == nil) {
                lock = [[NSRecursiveLock alloc] init];
                objc_setAssociatedObject(controller, &PearsDocumentControllerLockKey,
                                         lock, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
    }
    return lock;
}

static NSMutableArray *PearsDocumentsForController(NSDocumentController *controller)
{
    NSMutableArray *documents = objc_getAssociatedObject(
        controller, &PearsDocumentControllerDocumentsKey);
    if (documents == nil) {
        documents = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(controller, &PearsDocumentControllerDocumentsKey,
                                 documents, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return documents;
}

static NSMutableArray *PearsRecentURLsForController(NSDocumentController *controller)
{
    NSMutableArray *urls = objc_getAssociatedObject(controller,
                                                     &PearsDocumentControllerRecentURLsKey);
    if (urls == nil) {
        urls = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(controller, &PearsDocumentControllerRecentURLsKey,
                                 urls, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return urls;
}

@implementation NSDocumentController

+ (NSDocumentController *)sharedDocumentController
{
    @synchronized(self) {
        if (PearsSharedDocumentController == nil)
            PearsSharedDocumentController = [[self alloc] init];
        return PearsSharedDocumentController;
    }
}

- (instancetype)init
{
    self = [super init];
    if (self != nil)
        (void)PearsDocumentsForController(self);
    return self;
}

- (NSArray *)documents
{
    // Return a stable snapshot: clients cannot mutate the controller's registry.
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    NSArray *snapshot = [PearsDocumentsForController(self) copy];
    [lock unlock];
    return snapshot;
}

- (NSDocument *)currentDocument
{
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    NSDocument *document = PearsDocumentsForController(self).lastObject;
    [lock unlock];
    return document;
}

- (NSDocument *)documentForURL:(NSURL *)url
{
    if (url == nil)
        return nil;

    // Search newest registrations first, matching the controller's current-document
    // ordering while comparing URLs by value rather than object identity.
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    NSArray *documents = [PearsDocumentsForController(self) copy];
    for (NSDocument *document in [documents reverseObjectEnumerator]) {
        NSURL *documentURL = document.fileURL;
        if (documentURL != nil && [documentURL isEqual:url]) {
            [lock unlock];
            return document;
        }
    }
    [lock unlock];
    return nil;
}

- (void)addDocument:(NSDocument *)document
{
    if (document == nil)
        return;
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    NSMutableArray *documents = PearsDocumentsForController(self);
    NSUInteger existingIndex = [documents indexOfObjectIdenticalTo:document];
    if (existingIndex == NSNotFound) {
        [documents addObject:document];
    } else if (existingIndex + 1 != documents.count) {
        [documents removeObjectAtIndex:existingIndex];
        [documents addObject:document];
    }
    [lock unlock];
    [self noteNewRecentDocument:document];
}

- (void)removeDocument:(NSDocument *)document
{
    if (document == nil)
        return;
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    [PearsDocumentsForController(self) removeObjectIdenticalTo:document];
    [lock unlock];
}

- (NSUInteger)maximumRecentDocumentCount
{
    return 10;
}

- (NSArray *)recentDocumentURLs
{
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    NSArray *snapshot = [PearsRecentURLsForController(self) copy];
    [lock unlock];
    return snapshot;
}

- (void)noteNewRecentDocument:(NSDocument *)document
{
    if (document != nil)
        [self noteNewRecentDocumentURL:document.fileURL];
}

- (void)noteNewRecentDocumentURL:(NSURL *)url
{
    if (url == nil || !url.isFileURL)
        return;
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    NSMutableArray *urls = PearsRecentURLsForController(self);
    NSUInteger index = [urls indexOfObject:url];
    if (index != NSNotFound)
        [urls removeObjectAtIndex:index];
    [urls insertObject:[url copy] atIndex:0];
    NSUInteger maximum = self.maximumRecentDocumentCount;
    while (urls.count > maximum)
        [urls removeLastObject];
    [lock unlock];
}

- (void)clearRecentDocuments:(id)sender
{
    (void)sender;
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    [PearsRecentURLsForController(self) removeAllObjects];
    [lock unlock];
}

@end
