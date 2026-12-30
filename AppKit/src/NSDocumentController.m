// SPDX-License-Identifier: MIT
#import <AppKit/NSDocumentController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSUserDefaults.h>
#import <AppKit/NSDocument.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsDocumentControllerDocumentsKey;
static char PearsDocumentControllerRecentURLsKey;
static char PearsDocumentControllerLockKey;
static char PearsDocumentControllerAutosavingDelayKey;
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
    NSArray *savedURLs = [[NSUserDefaults standardUserDefaults]
        objectForKey:@"NSRecentDocumentURLs"];
    if ([savedURLs isKindOfClass:[NSArray class]]) {
        NSMutableArray *recent = PearsRecentURLsForController(self);
        for (id url in savedURLs)
            if ([url isKindOfClass:[NSURL class]] && [url isFileURL] &&
                [recent indexOfObject:url] == NSNotFound)
                [recent addObject:[url copy]];
        while (recent.count > self.maximumRecentDocumentCount)
            [recent removeLastObject];
    }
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
    [[NSUserDefaults standardUserDefaults] setObject:[urls copy]
                                               forKey:@"NSRecentDocumentURLs"];
    [lock unlock];
}

- (void)clearRecentDocuments:(id)sender
{
    (void)sender;
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    [PearsRecentURLsForController(self) removeAllObjects];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"NSRecentDocumentURLs"];
    [lock unlock];
}

- (NSString *)currentDirectory
{
    NSURL *url = self.currentDocument.fileURL;
    return url.isFileURL ? url.URLByDeletingLastPathComponent.path : nil;
}

- (double)autosavingDelay
{
    NSNumber *delay = objc_getAssociatedObject(self,
        &PearsDocumentControllerAutosavingDelayKey);
    return delay == nil ? 30.0 : delay.doubleValue;
}

- (void)setAutosavingDelay:(double)delay
{
    if (!isfinite(delay) || delay < 0.0)
        return;
    objc_setAssociatedObject(self, &PearsDocumentControllerAutosavingDelayKey,
        [NSNumber numberWithDouble:delay], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // Existing documents observe the controller delay when their next edit schedules autosave.
}

- (Class)documentClassForType:(NSString *)typeName
{
    if (typeName == nil)
        return Nil;
    // Registered document classes can publish their supported type names.
    for (NSString *className in self.documentClassNames) {
        Class candidate = NSClassFromString(className);
        if (candidate == Nil)
            continue;
        SEL typesSelector = sel_registerName("writableTypes");
        if ([candidate respondsToSelector:typesSelector]) {
            id types = ((id (*)(id, SEL))objc_msgSend)(candidate, typesSelector);
            if ([types containsObject:typeName])
                return candidate;
        }
    }
    return Nil;
}

- (NSArray *)documentClassNames
{
    return objc_getAssociatedObject(self, &PearsDocumentControllerDocumentsKey) != nil
        ? [NSArray array] : [NSArray array];
}

- (NSString *)typeFromFileExtension:(NSString *)extension
{
    if (extension.length == 0)
        return nil;
    NSString *normalized = [extension hasPrefix:@"."] ? [extension substringFromIndex:1] : extension;
    for (NSString *className in self.documentClassNames) {
        Class candidate = NSClassFromString(className);
        SEL typesSelector = sel_registerName("writableTypes");
        if (candidate != Nil && [candidate respondsToSelector:typesSelector]) {
            for (NSString *type in ((id (*)(id, SEL))objc_msgSend)(candidate, typesSelector)) {
                SEL extensionsSelector = sel_registerName("fileExtensionsFromType:");
                if ([self respondsToSelector:extensionsSelector] &&
                    [((id (*)(id, SEL, id))objc_msgSend)(self, extensionsSelector, type)
                        containsObject:normalized])
                    return type;
            }
        }
    }
    return nil;
}

- (NSArray *)fileExtensionsFromType:(NSString *)typeName
{
    (void)typeName;
    return [NSArray array];
}

- (NSString *)displayNameForType:(NSString *)typeName
{
    return typeName;
}

- (NSDocument *)makeUntitledDocumentOfType:(NSString *)typeName error:(id *)error
{
    Class documentClass = [self documentClassForType:typeName];
    if (documentClass == Nil) {
        if (error != NULL)
            *error = nil;
        return nil;
    }
    SEL selector = sel_registerName("init");
    NSDocument *document = ((id (*)(id, SEL))objc_msgSend)([documentClass alloc], selector);
    if (document != nil)
        [self addDocument:document];
    return document;
}

- (NSDocument *)openUntitledDocumentAndDisplay:(BOOL)display error:(id *)error
{
    (void)display;
    return [self makeUntitledDocumentOfType:nil error:error];
}

- (NSDocument *)openDocumentWithContentsOfURL:(NSURL *)url display:(BOOL)display error:(id *)error
{
    (void)display;
    NSDocument *existing = [self documentForURL:url];
    if (existing != nil)
        return existing;
    NSString *type = [self typeFromFileExtension:url.pathExtension];
    Class documentClass = [self documentClassForType:type];
    if (documentClass == Nil) {
        if (error != NULL)
            *error = nil;
        return nil;
    }
    SEL selector = sel_registerName("initWithContentsOfURL:ofType:error:");
    NSDocument *document = ((id (*)(id, SEL, id, id, id *))objc_msgSend)(
        [documentClass alloc], selector, url, type, error);
    if (document != nil)
        [self addDocument:document];
    return document;
}

- (NSDocument *)duplicateDocumentWithContentsOfURL:(NSURL *)url copying:(BOOL)copying
                                       displayName:(NSString *)name error:(id *)error
{
    (void)copying;
    (void)name;
    NSDocument *source = [self openDocumentWithContentsOfURL:url display:NO error:error];
    if (source == nil)
        return nil;
    SEL duplicateSelector = sel_registerName("duplicate");
    if (![source respondsToSelector:duplicateSelector])
        return nil;
    NSDocument *duplicate = ((id (*)(id, SEL))objc_msgSend)(source, duplicateSelector);
    if (duplicate != nil)
        [self addDocument:duplicate];
    return duplicate;
}

- (void)closeAllDocumentsWithDelegate:(id)delegate didCloseAllSelector:(SEL)selector
                          contextInfo:(void *)contextInfo
{
    BOOL closed = [self closeAllDocuments];
    if (delegate != nil && selector != NULL && [delegate respondsToSelector:selector])
        ((void (*)(id, SEL, NSDocumentController *, BOOL, void *))objc_msgSend)(
            delegate, selector, self, closed, contextInfo);
}

- (void)populateOpenRecentMenu:(NSMenu *)menu
{
    (void)menu;
    // TODO: Build recent menu items once NSMenuItem represented-object dispatch is available.
}

- (void)validateMenuItem:(id)item
{
    (void)item;
}

- (BOOL)hasEditedDocuments
{
    SEL editedSelector = sel_registerName("isDocumentEdited");
    for (id document in self.documents) {
        if ([document respondsToSelector:editedSelector] &&
            ((BOOL (*)(id, SEL))objc_msgSend)(document, editedSelector))
            return YES;
    }
    return NO;
}

- (BOOL)closeAllDocuments
{
    NSArray *snapshot = self.documents;
    SEL closeSelector = sel_registerName("close");
    for (id document in [snapshot reverseObjectEnumerator]) {
        if (![document respondsToSelector:closeSelector])
            continue;
        ((void (*)(id, SEL))objc_msgSend)(document, closeSelector);
        // A close may be vetoed asynchronously; only succeed once the
        // document actually unregisters itself.
        if ([self.documents indexOfObjectIdenticalTo:document] != NSNotFound)
            return NO;
    }
    return YES;
}

- (void)saveAllDocuments:(id)sender
{
    (void)sender;
    SEL saveSelector = sel_registerName("saveDocument:");
    for (id document in self.documents)
        if ([document respondsToSelector:saveSelector])
            ((void (*)(id, SEL, id))objc_msgSend)(document, saveSelector, self);
}

@end
