// SPDX-License-Identifier: MIT
#import <AppKit/NSDocumentController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSTimer.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSUserDefaults.h>
#import <AppKit/NSDocument.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSAlert.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSError.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsDocumentControllerDocumentsKey;
static char PearsDocumentControllerRecentURLsKey;
static char PearsDocumentControllerLockKey;
static char PearsDocumentControllerAutosavingDelayKey;
static char PearsDocumentControllerAutosaveTimersKey;
static char PearsDocumentControllerClassNamesKey;
static char PearsDocumentControllerTypeMapKey;
static char PearsDocumentControllerReviewStateKey;
extern char PearsDocumentControllerOwnerKey;
static NSDocumentController *PearsSharedDocumentController;

static void PearsShowDocument(NSDocument *document, id sender)
{
    if (document == nil)
        return;
    SEL showWindowsSelector = sel_registerName("showWindows");
    if ([document respondsToSelector:showWindowsSelector]) {
        ((void (*)(id, SEL))objc_msgSend)(document, showWindowsSelector);
        return;
    }
    SEL controllersSelector = sel_registerName("windowControllers");
    if (![document respondsToSelector:controllersSelector])
        return;
    id controllers = ((id (*)(id, SEL))objc_msgSend)(document,
                                                      controllersSelector);
    if (![controllers respondsToSelector:@selector(objectEnumerator)])
        return;
    for (id controller in controllers) {
        SEL showSelector = sel_registerName("showWindow:");
        if ([controller respondsToSelector:showSelector])
            ((void (*)(id, SEL, id))objc_msgSend)(controller, showSelector,
                                                   sender);
    }
}

@interface NSDocumentController (PearsDocumentReview)
- (void)_reviewNextDocument;
- (void)_finishDocumentReview:(BOOL)reviewed;
- (void)_reviewDocumentDidSave:(id)document didSave:(BOOL)didSave
                   contextInfo:(void *)contextInfo;
@end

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

static NSMutableDictionary *PearsAutosaveTimers(NSDocumentController *controller)
{
    NSMutableDictionary *timers = objc_getAssociatedObject(
        controller, &PearsDocumentControllerAutosaveTimersKey);
    if (timers == nil) {
        timers = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(controller,
            &PearsDocumentControllerAutosaveTimersKey, timers,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return timers;
}

static NSDictionary *PearsDocumentTypeMap(NSDocumentController *controller)
{
    NSDictionary *cached = objc_getAssociatedObject(controller,
        &PearsDocumentControllerTypeMapKey);
    if (cached != nil)
        return cached;
    NSMutableDictionary *types = [NSMutableDictionary dictionary];
    for (NSBundle *bundle in [NSBundle allBundles]) {
        NSDictionary *info = bundle.infoDictionary;
        id declarations = info[@"CFBundleDocumentTypes"];
        if (![declarations isKindOfClass:[NSArray class]])
            continue;
        for (id declaration in declarations) {
            if (![declaration isKindOfClass:[NSDictionary class]])
                continue;
            NSString *className = declaration[@"NSDocumentClass"];
            NSArray *identifiers = declaration[@"LSItemContentTypes"];
            if (![className isKindOfClass:[NSString class]])
                continue;
            if (![identifiers isKindOfClass:[NSArray class]]) {
                id extensions = declaration[@"CFBundleTypeExtensions"];
                if ([extensions isKindOfClass:[NSArray class]]) {
                    for (id extension in extensions) {
                        if (![extension isKindOfClass:[NSString class]])
                            continue;
                        NSString *identifier = [@"dyn." stringByAppendingString:
                            [extension lowercaseString]];
                        if (types[identifier] == nil)
                            types[identifier] = className;
                    }
                }
                continue;
            }
            for (id identifier in identifiers) {
                if ([identifier isKindOfClass:[NSString class]] &&
                    types[identifier] == nil)
                    types[identifier] = className;
            }
        }
    }
    objc_setAssociatedObject(controller, &PearsDocumentControllerTypeMapKey,
        [types copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return objc_getAssociatedObject(controller, &PearsDocumentControllerTypeMapKey);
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
    if (self == nil)
        return nil;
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

- (NSDocument *)documentForWindow:(NSWindow *)window
{
    if (window == nil)
        return nil;
    for (NSDocument *document in [self.documents reverseObjectEnumerator]) {
        for (id controller in document.windowControllers) {
            SEL selector = sel_registerName("windowIfLoaded");
            if ([controller respondsToSelector:selector] &&
                ((id (*)(id, SEL))objc_msgSend)(controller, selector) == window)
                return document;
        }
    }
    return nil;
}

- (NSDocument *)documentForFileName:(NSString *)fileName
{
    if (![fileName isKindOfClass:[NSString class]])
        return nil;
    for (NSDocument *document in [self.documents reverseObjectEnumerator])
        if ([document.fileURL.lastPathComponent isEqualToString:fileName])
            return document;
    return nil;
}

- (NSString *)defaultType
{
    NSArray *names = self.documentClassNames;
    for (NSString *className in names) {
        Class candidate = NSClassFromString(className);
        SEL selector = @selector(writableTypes);
        if (candidate != Nil && [candidate respondsToSelector:selector]) {
            id types = ((id (*)(id, SEL))objc_msgSend)(candidate, selector);
            if ([types isKindOfClass:[NSArray class]] && [types count] != 0)
                return [types firstObject];
        }
    }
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
    objc_setAssociatedObject(document, &PearsDocumentControllerOwnerKey, self,
                             OBJC_ASSOCIATION_ASSIGN);
    [lock unlock];
    if ([document respondsToSelector:sel_registerName("isDocumentEdited")])
        [self _scheduleAutosaveForDocument:document];
    [self noteNewRecentDocument:document];
}

- (void)removeDocument:(NSDocument *)document
{
    if (document == nil)
        return;
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    [PearsDocumentsForController(self) removeObjectIdenticalTo:document];
    if (objc_getAssociatedObject(document, &PearsDocumentControllerOwnerKey) == self)
        objc_setAssociatedObject(document, &PearsDocumentControllerOwnerKey, nil,
                                 OBJC_ASSOCIATION_ASSIGN);
    [PearsAutosaveTimers(self) removeObjectForKey:
        [NSValue valueWithPointer:(__bridge const void *)document]];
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
    NSArray *documents = self.documents;
    for (id document in documents)
        if ([document respondsToSelector:sel_registerName("isDocumentEdited")])
            [self _scheduleAutosaveForDocument:document];
}

- (void)_scheduleAutosaveForDocument:(id)document
{
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    NSMutableDictionary *timers = PearsAutosaveTimers(self);
    NSValue *key = [NSValue valueWithPointer:(__bridge const void *)document];
    [timers removeObjectForKey:key];
    if (self.autosavingDelay > 0.0) {
        id timer = [NSTimer scheduledTimerWithTimeInterval:self.autosavingDelay
            target:self selector:@selector(_autosaveDocumentTimer:)
            userInfo:document repeats:NO];
        if (timer != nil)
            timers[key] = timer;
    }
    [lock unlock];
}

- (void)_autosaveDocumentTimer:(NSTimer *)timer
{
    id document = timer.userInfo;
    if (document == nil || [self.documents indexOfObjectIdenticalTo:document] ==
        NSNotFound)
        return;
    if ([document respondsToSelector:sel_registerName("isDocumentEdited")] &&
        !((BOOL (*)(id, SEL))objc_msgSend)(document,
            sel_registerName("isDocumentEdited")))
        return;
    NSRecursiveLock *lock = PearsDocumentControllerLock(self);
    [lock lock];
    [PearsAutosaveTimers(self) removeObjectForKey:
        [NSValue valueWithPointer:(__bridge const void *)document]];
    [lock unlock];
    SEL selector = sel_registerName("autosaveDocumentWithDelegate:didAutosaveSelector:contextInfo:");
    if ([document respondsToSelector:selector])
        ((void (*)(id, SEL, id, SEL, void *))objc_msgSend)(document, selector,
            nil, NULL, NULL);
    else {
        SEL saveSelector = sel_registerName("saveDocument:");
        if ([document respondsToSelector:saveSelector])
            ((void (*)(id, SEL, id))objc_msgSend)(document, saveSelector, self);
    }
    if ([document respondsToSelector:sel_registerName("isDocumentEdited")] &&
        ((BOOL (*)(id, SEL))objc_msgSend)(document,
            sel_registerName("isDocumentEdited")))
        [self _scheduleAutosaveForDocument:document];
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
    Class declared = NSClassFromString(PearsDocumentTypeMap(self)[typeName]);
    if (declared != Nil)
        return declared;
    return Nil;
}

- (NSArray *)documentClassNames
{
    NSArray *names = objc_getAssociatedObject(self,
        &PearsDocumentControllerClassNamesKey);
    if (names != nil)
        return names;
    NSMutableArray *discovered = [NSMutableArray array];
    for (NSBundle *bundle in [NSBundle allBundles]) {
        id declarations = bundle.infoDictionary[@"CFBundleDocumentTypes"];
        if (![declarations isKindOfClass:[NSArray class]])
            continue;
        for (id declaration in declarations) {
            NSString *className = [declaration isKindOfClass:[NSDictionary class]] ?
                declaration[@"NSDocumentClass"] : nil;
            if ([className isKindOfClass:[NSString class]] &&
                ![discovered containsObject:className])
                [discovered addObject:className];
        }
    }
    return [discovered copy];
}

- (NSString *)typeFromFileExtension:(NSString *)extension
{
    if (extension.length == 0)
        return nil;
    NSString *normalized = [extension hasPrefix:@"."] ? [extension substringFromIndex:1] : extension;
    NSString *lowercaseExtension = [normalized lowercaseString];
    for (NSString *className in self.documentClassNames) {
        Class candidate = NSClassFromString(className);
        SEL typesSelector = sel_registerName("writableTypes");
        if (candidate != Nil && [candidate respondsToSelector:typesSelector]) {
            for (NSString *type in ((id (*)(id, SEL))objc_msgSend)(candidate, typesSelector)) {
                SEL extensionsSelector = sel_registerName("fileExtensionsFromType:");
                if ([self respondsToSelector:extensionsSelector]) {
                    NSArray *extensions =
                        ((id (*)(id, SEL, id))objc_msgSend)(self,
                            extensionsSelector, type);
                    if (![extensions isKindOfClass:[NSArray class]])
                        continue;
                    for (id candidateExtension in extensions)
                        if ([candidateExtension isKindOfClass:[NSString class]] &&
                            [candidateExtension caseInsensitiveCompare:
                                lowercaseExtension] == NSOrderedSame)
                            return type;
                }
            }
        }
    }
    for (NSBundle *bundle in [NSBundle allBundles]) {
        id declarations = bundle.infoDictionary[@"CFBundleDocumentTypes"];
        if (![declarations isKindOfClass:[NSArray class]])
            continue;
        for (id declaration in declarations) {
            if (![declaration isKindOfClass:[NSDictionary class]])
                continue;
            id extensions = declaration[@"CFBundleTypeExtensions"];
            id identifiers = declaration[@"LSItemContentTypes"];
            if (![extensions isKindOfClass:[NSArray class]] ||
                ![identifiers isKindOfClass:[NSArray class]])
                continue;
            for (id candidate in extensions)
                if ([candidate isKindOfClass:[NSString class]] &&
                    [candidate caseInsensitiveCompare:normalized] == NSOrderedSame) {
                    if ([identifiers count] != 0)
                        return [identifiers firstObject];
                    return [@"dyn." stringByAppendingString:lowercaseExtension];
                }
        }
    }
    return PearsDocumentTypeMap(self)[
        [@"dyn." stringByAppendingString:lowercaseExtension]] != nil ?
        [@"dyn." stringByAppendingString:lowercaseExtension] : nil;
}

- (NSArray *)fileExtensionsFromType:(NSString *)typeName
{
    if (![typeName isKindOfClass:[NSString class]] || typeName.length == 0)
        return @[];
    for (NSString *className in self.documentClassNames) {
        Class candidate = NSClassFromString(className);
        SEL typesSelector = sel_registerName("writableTypes");
        if (candidate == Nil || ![candidate respondsToSelector:typesSelector])
            continue;
        NSArray *types = ((id (*)(id, SEL))objc_msgSend)(candidate, typesSelector);
        if (![types containsObject:typeName])
            continue;
        SEL extensionSelector = sel_registerName("fileExtensionsFromType:");
        if ([candidate respondsToSelector:extensionSelector]) {
            id extensions = ((id (*)(id, SEL, id))objc_msgSend)(
                candidate, extensionSelector, typeName);
            if ([extensions isKindOfClass:[NSArray class]])
                return [extensions copy];
        }
        return @[];
    }
    for (NSBundle *bundle in [NSBundle allBundles]) {
        id declarations = bundle.infoDictionary[@"CFBundleDocumentTypes"];
        if (![declarations isKindOfClass:[NSArray class]])
            continue;
        for (id declaration in declarations) {
            id identifiers = [declaration isKindOfClass:[NSDictionary class]] ?
                declaration[@"LSItemContentTypes"] : nil;
            if (![identifiers isKindOfClass:[NSArray class]] ||
                ![identifiers containsObject:typeName])
                continue;
            id extensions = declaration[@"CFBundleTypeExtensions"];
            if ([extensions isKindOfClass:[NSArray class]])
                return [extensions copy];
        }
    }
    return @[];
}

- (NSString *)displayNameForType:(NSString *)typeName
{
    for (NSBundle *bundle in [NSBundle allBundles]) {
        id declarations = bundle.infoDictionary[@"CFBundleDocumentTypes"];
        if (![declarations isKindOfClass:[NSArray class]])
            continue;
        for (id declaration in declarations) {
            if ([declaration isKindOfClass:[NSDictionary class]] &&
                [declaration[@"LSItemContentTypes"] containsObject:typeName] &&
                [declaration[@"CFBundleTypeName"] isKindOfClass:[NSString class]])
                return declaration[@"CFBundleTypeName"];
        }
    }
    return typeName;
}

- (NSDocument *)makeUntitledDocumentOfType:(NSString *)typeName error:(id *)error
{
    if (error != NULL)
        *error = nil;
    if (typeName == nil) {
        for (NSString *className in self.documentClassNames) {
            Class candidate = NSClassFromString(className);
            SEL typesSelector = sel_registerName("writableTypes");
            if (candidate == Nil || ![candidate respondsToSelector:typesSelector])
                continue;
            id types = ((id (*)(id, SEL))objc_msgSend)(candidate, typesSelector);
            if ([types isKindOfClass:[NSArray class]] && [types count] != 0) {
                typeName = [types firstObject];
                break;
            }
        }
    }
    Class documentClass = [self documentClassForType:typeName];
    if (documentClass == Nil) {
        if (error != NULL)
            *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:259
                userInfo:@{ NSLocalizedDescriptionKey:
                    @"No writable document type is registered." }];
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
    NSDocument *document = [self makeUntitledDocumentOfType:nil error:error];
    if (document != nil && display)
        PearsShowDocument(document, self);
    return document;
}

- (NSDocument *)openDocumentWithContentsOfURL:(NSURL *)url display:(BOOL)display error:(id *)error
{
    if (error != NULL)
        *error = nil;
    if (url == nil || ![url isFileURL]) {
        if (error != NULL)
            *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:260
                userInfo:@{ NSLocalizedDescriptionKey:
                    @"A file URL is required to open a document." }];
        return nil;
    }
    NSDocument *existing = [self documentForURL:url];
    if (existing != nil) {
        if (display)
            PearsShowDocument(existing, self);
        return existing;
    }
    NSString *type = [self typeFromFileExtension:url.pathExtension];
    Class documentClass = [self documentClassForType:type];
    if (documentClass == Nil) {
        if (error != NULL)
            *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:259
                userInfo:@{ NSLocalizedDescriptionKey:
                    @"No document class is registered for this file type." }];
        return nil;
    }
    SEL selector = sel_registerName("initWithContentsOfURL:ofType:error:");
    NSDocument *document = ((id (*)(id, SEL, id, id, id *))objc_msgSend)(
        [documentClass alloc], selector, url, type, error);
    if (document != nil)
        [self addDocument:document];
    if (document != nil && display)
        PearsShowDocument(document, self);
    return document;
}

- (NSDocument *)duplicateDocumentWithContentsOfURL:(NSURL *)url copying:(BOOL)copying
                                       displayName:(NSString *)name error:(id *)error
{
    NSDocument *source = [self openDocumentWithContentsOfURL:url display:NO error:error];
    if (source == nil)
        return nil;
    SEL duplicateSelector = sel_registerName("duplicate");
    if (![source respondsToSelector:duplicateSelector])
        return nil;
    NSDocument *duplicate = ((id (*)(id, SEL))objc_msgSend)(source, duplicateSelector);
    if (duplicate != nil) {
        if (name.length != 0 && [duplicate respondsToSelector:
                sel_registerName("setDisplayName:")])
            ((void (*)(id, SEL, id))objc_msgSend)(duplicate,
                sel_registerName("setDisplayName:"), name);
    if (copying) {
            SEL copySelector = sel_registerName("copyFileURL");
            if ([duplicate respondsToSelector:copySelector])
                ((void (*)(id, SEL))objc_msgSend)(duplicate, copySelector);
        }
        [self addDocument:duplicate];
    }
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
    if (![menu isKindOfClass:[NSMenu class]])
        return;
    [menu removeAllItems];
    for (NSURL *url in self.recentDocumentURLs) {
        NSString *title = url.lastPathComponent ?: url.path;
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title
            action:@selector(_openRecentDocument:) keyEquivalent:@""];
        item.target = self;
        item.representedObject = url;
        [menu addItem:item];
    }
}

- (void)_openRecentDocument:(NSMenuItem *)item
{
    NSURL *url = item.representedObject;
    if ([url isKindOfClass:[NSURL class]])
        (void)[self openDocumentWithContentsOfURL:url display:YES error:NULL];
}

- (BOOL)validateMenuItem:(id)item
{
    (void)item;
    return YES;
}

- (BOOL)validateUserInterfaceItem:(id)item
{
    (void)item;
    return YES;
}

- (NSString *)typeForContentsOfURL:(NSURL *)url error:(id *)error
{
    if (error != NULL)
        *error = nil;
    if (url == nil || !url.isFileURL)
        return nil;
    return [self typeFromFileExtension:url.pathExtension];
}

- (NSDocument *)makeDocumentWithContentsOfURL:(NSURL *)url
                                       ofType:(NSString *)typeName
                                        error:(id *)error
{
    if (error != NULL)
        *error = nil;
    Class documentClass = [self documentClassForType:typeName];
    if (documentClass == Nil) {
        if (error != NULL)
            *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:259
                userInfo:@{ NSLocalizedDescriptionKey:
                    @"No document class is registered for this file type." }];
        return nil;
    }
    NSDocument *document = [[documentClass alloc]
        initWithContentsOfURL:url ofType:typeName error:error];
    if (document != nil)
        [self addDocument:document];
    return document;
}

- (NSDocument *)makeUntitledDocumentOfType:(NSString *)typeName
{
    return [self makeUntitledDocumentOfType:typeName error:NULL];
}

- (NSDocument *)openDocumentWithContentsOfURL:(NSURL *)url display:(BOOL)display
{
    return [self openDocumentWithContentsOfURL:url display:display error:NULL];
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

- (BOOL)reviewUnsavedDocumentsWithAlertTitle:(NSString *)title
    cancellable:(BOOL)cancellable delegate:(id)delegate
    didReviewAllSelector:(SEL)selector contextInfo:(void *)contextInfo
{
    if (objc_getAssociatedObject(self, &PearsDocumentControllerReviewStateKey) != nil)
        return NO;
    NSMutableArray *edited = [NSMutableArray array];
    SEL editedSelector = sel_registerName("isDocumentEdited");
    for (id document in self.documents)
        if ([document respondsToSelector:editedSelector] &&
            ((BOOL (*)(id, SEL))objc_msgSend)(document, editedSelector))
            [edited addObject:document];
    if (edited.count == 0) {
        if (delegate != nil && selector != NULL &&
            [delegate respondsToSelector:selector])
            ((void (*)(id, SEL, NSDocumentController *, BOOL, void *))objc_msgSend)(
                delegate, selector, self, YES, contextInfo);
        return YES;
    }

    NSDictionary *state = @{
        @"documents": edited,
        @"index": @0,
        @"title": [title isKindOfClass:[NSString class]] ? title : @"Review Documents",
        @"cancellable": @(cancellable),
        @"delegate": delegate ?: [NSNull null],
        @"selector": [NSValue valueWithPointer:(const void *)selector],
        @"context": [NSValue valueWithPointer:contextInfo]
    };
    objc_setAssociatedObject(self, &PearsDocumentControllerReviewStateKey,
                             state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _reviewNextDocument];
    return NO;
}

- (void)_finishDocumentReview:(BOOL)reviewed
{
    NSDictionary *state = objc_getAssociatedObject(
        self, &PearsDocumentControllerReviewStateKey);
    if (state == nil)
        return;
    objc_setAssociatedObject(self, &PearsDocumentControllerReviewStateKey,
                             nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id delegate = state[@"delegate"];
    SEL selector = (SEL)[state[@"selector"] pointerValue];
    if (delegate != [NSNull null] && selector != NULL &&
        [delegate respondsToSelector:selector])
        ((void (*)(id, SEL, NSDocumentController *, BOOL, void *))objc_msgSend)(
            delegate, selector, self, reviewed, [state[@"context"] pointerValue]);
}

- (void)_reviewNextDocument
{
    NSDictionary *state = objc_getAssociatedObject(
        self, &PearsDocumentControllerReviewStateKey);
    if (state == nil)
        return;
    NSArray *documents = state[@"documents"];
    NSUInteger index = [state[@"index"] unsignedIntegerValue];
    while (index < documents.count) {
        id document = documents[index++];
        if (![document respondsToSelector:sel_registerName("isDocumentEdited")] ||
            !((BOOL (*)(id, SEL))objc_msgSend)(document,
                sel_registerName("isDocumentEdited")))
            continue;
        NSMutableDictionary *updated = [state mutableCopy];
        updated[@"index"] = @(index);
        updated[@"current"] = document;
        objc_setAssociatedObject(self, &PearsDocumentControllerReviewStateKey,
                                 updated, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        NSAlert *alert = [[NSAlert alloc] init];
        alert.alertStyle = NSWarningAlertStyle;
        alert.messageText = state[@"title"];
        alert.informativeText = [document respondsToSelector:
            sel_registerName("displayName")] ?
            ((id (*)(id, SEL))objc_msgSend)(document,
                sel_registerName("displayName")) : @"This document has unsaved changes.";
        [alert addButtonWithTitle:@"Save"];
        [alert addButtonWithTitle:@"Don’t Save"];
        if ([state[@"cancellable"] boolValue])
            [alert addButtonWithTitle:@"Cancel"];
        [alert beginSheetModalForWindow:nil completionHandler:^(long long response) {
            NSDictionary *currentState = objc_getAssociatedObject(
                self, &PearsDocumentControllerReviewStateKey);
            if (currentState == nil)
                return;
            id current = currentState[@"current"];
            if (response == NSAlertFirstButtonReturn) {
                SEL asyncSaveSelector = sel_registerName(
                    "saveDocumentWithDelegate:didSaveSelector:contextInfo:");
                if ([current respondsToSelector:asyncSaveSelector]) {
                    ((void (*)(id, SEL, id, SEL, void *))objc_msgSend)(
                        current, asyncSaveSelector, self,
                        sel_registerName("_reviewDocumentDidSave:didSave:contextInfo:"),
                        (__bridge void *)current);
                    return;
                }
                SEL saveSelector = sel_registerName("saveDocument:");
                if (![current respondsToSelector:saveSelector]) {
                    [self _finishDocumentReview:NO];
                    return;
                }
                ((void (*)(id, SEL, id))objc_msgSend)(current, saveSelector, self);
                if ([current respondsToSelector:sel_registerName("isDocumentEdited")] &&
                    ((BOOL (*)(id, SEL))objc_msgSend)(current,
                        sel_registerName("isDocumentEdited"))) {
                    [self _finishDocumentReview:NO];
                    return;
                }
                [self _reviewNextDocument];
            } else if (response == NSAlertSecondButtonReturn) {
                [self _reviewNextDocument];
            } else {
                [self _finishDocumentReview:NO];
            }
        }];
        return;
    }
    [self _finishDocumentReview:YES];
}

- (void)_reviewDocumentDidSave:(id)document didSave:(BOOL)didSave
                   contextInfo:(void *)contextInfo
{
    NSDictionary *state = objc_getAssociatedObject(
        self, &PearsDocumentControllerReviewStateKey);
    id current = state[@"current"];
    if (state == nil || current != document ||
        (__bridge void *)current != contextInfo)
        return;
    if (!didSave) {
        [self _finishDocumentReview:NO];
        return;
    }
    [self _reviewNextDocument];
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
