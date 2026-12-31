// SPDX-License-Identifier: MIT
#import <AppKit/NSPersistentDocument.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSError.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSFileManager.h>
#import <objc/message.h>

@implementation NSPersistentDocument

static NSError *PearsPersistentDocumentError(NSInteger code, NSString *message)
{
    return [NSError errorWithDomain:@"NSCocoaErrorDomain" code:code
        userInfo:@{ NSLocalizedDescriptionKey: message }];
}

- (NSManagedObjectContext *)managedObjectContext
{
    if (_managedObjectContext == nil) {
        Class modelClass = NSClassFromString(@"NSManagedObjectModel");
        Class coordinatorClass = NSClassFromString(
            @"NSPersistentStoreCoordinator");
        Class contextClass = NSClassFromString(@"NSManagedObjectContext");
        SEL mergedSelector = sel_registerName("mergedModelFromBundles:");
        id model = modelClass != Nil && [modelClass respondsToSelector:mergedSelector] ?
            ((id (*)(id, SEL, id))objc_msgSend)(modelClass, mergedSelector,
                                                 nil) : nil;
        SEL coordinatorInit =
            sel_registerName("initWithManagedObjectModel:");
        SEL contextInit = sel_registerName("initWithConcurrencyType:");
        if (model != nil && coordinatorClass != Nil && contextClass != Nil &&
            [coordinatorClass instancesRespondToSelector:coordinatorInit] &&
            [contextClass instancesRespondToSelector:contextInit]) {
            id coordinator = ((id (*)(id, SEL, id))objc_msgSend)(
                ((id (*)(id, SEL))objc_msgSend)(coordinatorClass,
                    sel_registerName("alloc")), coordinatorInit, model);
            id context = ((id (*)(id, SEL, NSInteger))objc_msgSend)(
                ((id (*)(id, SEL))objc_msgSend)(contextClass,
                    sel_registerName("alloc")), contextInit, 1);
            SEL setCoordinator = sel_registerName(
                "setPersistentStoreCoordinator:");
            if (coordinator != nil && context != nil &&
                [context respondsToSelector:setCoordinator]) {
                ((void (*)(id, SEL, id))objc_msgSend)(context, setCoordinator,
                                                       coordinator);
                _managedObjectModel = model;
                [self setManagedObjectContext:context];
            }
        }
    }
    return _managedObjectContext;
}

- (void)setManagedObjectContext:(NSManagedObjectContext *)context
{
    if (_managedObjectContext == context)
        return;
    id previous = _managedObjectContext;
    _managedObjectContext = context;
    if (previous != nil) {
        SEL coordinatorSelector = sel_registerName("persistentStoreCoordinator");
        id coordinator = [previous respondsToSelector:coordinatorSelector] ?
            ((id (*)(id, SEL))objc_msgSend)(previous, coordinatorSelector) : nil;
        SEL removeSelector = sel_registerName("removePersistentStore:error:");
        if (_store != nil && [coordinator respondsToSelector:removeSelector])
            ((BOOL (*)(id, SEL, id, NSError **))objc_msgSend)(coordinator,
                removeSelector, _store, NULL);
        _store = nil;
    }
    id managedContext = context;
    if (managedContext != nil && [managedContext respondsToSelector:@selector(setUndoManager:)])
        ((void (*)(id, SEL, id))objc_msgSend)(context,
            sel_registerName("setUndoManager:"), self.undoManager);
}

- (NSManagedObjectModel *)managedObjectModel
{
    if (_managedObjectModel != nil)
        return _managedObjectModel;
    id context = self.managedObjectContext;
    SEL coordinatorSelector = sel_registerName("persistentStoreCoordinator");
    id coordinator = context != nil && [context respondsToSelector:coordinatorSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(context, coordinatorSelector) : nil;
    SEL modelSelector = sel_registerName("managedObjectModel");
    if (coordinator != nil && [coordinator respondsToSelector:modelSelector])
        _managedObjectModel = ((id (*)(id, SEL))objc_msgSend)(coordinator, modelSelector);
    return _managedObjectModel;
}

- (NSString *)persistentStoreTypeForFileType:(NSString *)typeName
{
    (void)typeName;
    return @"SQLite";
}

- (BOOL)configurePersistentStoreCoordinatorForURL:(NSURL *)url
    ofType:(NSString *)typeName error:(NSError **)error
{
    if (url == nil) {
        if (error != NULL)
            *error = PearsPersistentDocumentError(513,
                @"A persistent store URL is required.");
        return NO;
    }
    return [self configurePersistentStoreCoordinatorForURL:url ofType:typeName
        modelConfiguration:nil storeOptions:nil error:error];
}

- (BOOL)configurePersistentStoreCoordinatorForURL:(NSURL *)url
    ofType:(NSString *)typeName modelConfiguration:(NSString *)configuration
    storeOptions:(id)options error:(NSError **)error
{
    id context = self.managedObjectContext;
    SEL selector = sel_registerName("persistentStoreCoordinator");
    id coordinator = context != nil && [context respondsToSelector:selector]
        ? ((id (*)(id, SEL))objc_msgSend)(context, selector) : nil;
    selector = sel_registerName("addPersistentStoreWithType:configuration:URL:options:error:");
    if (coordinator != nil && [coordinator respondsToSelector:selector]) {
        id result = ((id (*)(id, SEL, id, id, id, id, NSError **))objc_msgSend)(
            coordinator, selector, [self persistentStoreTypeForFileType:typeName],
            configuration, url, options, error);
        if (result != nil) {
            _store = result;
            return YES;
        }
        return NO;
    }
    if (error != NULL)
        *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:134000
            userInfo:@{ NSLocalizedDescriptionKey:
                @"Core Data persistent-store support is unavailable." }];
    return NO;
}

- (void)setUndoManager:(NSUndoManager *)manager
{
    [super setUndoManager:manager];
    id context = self.managedObjectContext;
    SEL selector = sel_registerName("setUndoManager:");
    if (context != nil && [context respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(context, selector, manager);
}

- (BOOL)hasUndoManager
{
    return [super hasUndoManager];
}

- (void)setHasUndoManager:(BOOL)enabled
{
    [super setHasUndoManager:enabled];
    id context = self.managedObjectContext;
    SEL selector = sel_registerName("setUndoManager:");
    if ([context respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(context, selector,
                                               enabled ? self.undoManager : nil);
}

- (BOOL)isEntireFileLoaded
{
    return YES;
}

- (void)setFileURL:(NSURL *)url
{
    NSURL *oldURL = self.fileURL;
    if (_store != nil && oldURL != nil && url != nil &&
        ![oldURL isEqual:url]) {
        id context = self.managedObjectContext;
        SEL coordinatorSelector = sel_registerName("persistentStoreCoordinator");
        id coordinator = [context respondsToSelector:coordinatorSelector] ?
            ((id (*)(id, SEL))objc_msgSend)(context, coordinatorSelector) : nil;
        SEL migrateSelector = sel_registerName(
            "migratePersistentStore:toURL:options:withType:error:");
        NSError *moveError = nil;
        id migrated = [coordinator respondsToSelector:migrateSelector] ?
            ((id (*)(id, SEL, id, id, id, id, NSError **))objc_msgSend)(
                coordinator, migrateSelector, _store, url, nil,
                [self persistentStoreTypeForFileType:self.fileType],
                &moveError) : nil;
        if (migrated == nil)
            return;
        _store = migrated;
    }
    [super setFileURL:url];
    _managedObjectModel = nil;
}

- (BOOL)readFromURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error
{
    if (![super readFromURL:url ofType:typeName error:error])
        return NO;
    return [self configurePersistentStoreCoordinatorForURL:url ofType:typeName
        error:error];
}

- (BOOL)writeToURL:(NSURL *)url ofType:(NSString *)typeName
    forSaveOperation:(NSSaveOperationType)operation
    originalContentsURL:(NSURL *)contentsURL error:(NSError **)error
{
    id context = self.managedObjectContext;
    SEL saveSelector = sel_registerName("save:");
    if (context != nil && [context respondsToSelector:saveSelector] &&
        !((BOOL (*)(id, SEL, NSError **))objc_msgSend)(context, saveSelector, error))
        return NO;
    return [super writeToURL:url ofType:typeName forSaveOperation:operation
        originalContentsURL:contentsURL error:error];
}

- (BOOL)writeSafelyToURL:(NSURL *)url ofType:(NSString *)typeName
    forSaveOperation:(NSSaveOperationType)operation error:(NSError **)error
{
    id context = self.managedObjectContext;
    SEL saveSelector = sel_registerName("save:");
    if ([context respondsToSelector:saveSelector] &&
        !((BOOL (*)(id, SEL, NSError **))objc_msgSend)(context, saveSelector,
                                                       error))
        return NO;
    SEL safeWrite = sel_registerName(
        "writeSafelyToURL:ofType:forSaveOperation:error:");
    // NSDocument's concrete implementation is the atomic fallback for
    // non-Core-Data stores; call its normal save path here to avoid recursion.
    (void)safeWrite;
    return [super writeToURL:url ofType:typeName forSaveOperation:operation
        originalContentsURL:self.fileURL error:error];
}

- (BOOL)revertToContentsOfURL:(NSURL *)url ofType:(NSString *)typeName
    error:(NSError **)error
{
    id context = self.managedObjectContext;
    SEL rollback = sel_registerName("rollback");
    if ([context respondsToSelector:rollback])
        ((void (*)(id, SEL))objc_msgSend)(context, rollback);
    [self setManagedObjectContext:nil];
    _managedObjectModel = nil;
    _store = nil;
    return [self readFromURL:url ofType:typeName error:error];
}

- (NSURL *)backupFileURL
{
    NSURL *url = self.fileURL;
    if (url == nil)
        return nil;
    return [url URLByAppendingPathExtension:@"backup"];
}

- (void)moveToURL:(NSURL *)url completionHandler:(void (^)(NSError *))handler
{
    NSError *error = nil;
    NSURL *oldURL = self.fileURL;
    if (url == nil || oldURL == nil) {
        error = PearsPersistentDocumentError(513,
            @"Both source and destination URLs are required.");
    } else {
        self.fileURL = url;
        if (![self.fileURL isEqual:url])
            error = PearsPersistentDocumentError(512,
                @"The persistent store could not be moved.");
    }
    if (handler != nil)
        handler(error);
}

- (void)close
{
    [super close];
    self.managedObjectContext = nil;
    _store = nil;
}

@end
