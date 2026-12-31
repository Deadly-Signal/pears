// SPDX-License-Identifier: MIT
#import <AppKit/NSPersistentDocument.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSError.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

@implementation NSPersistentDocument

- (NSManagedObjectContext *)managedObjectContext
{
    return _managedObjectContext;
}

- (void)setManagedObjectContext:(NSManagedObjectContext *)context
{
    if (_managedObjectContext == context)
        return;
    _managedObjectContext = context;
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

- (void)setFileURL:(NSURL *)url
{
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

- (void)close
{
    [super close];
    self.managedObjectContext = nil;
    _store = nil;
}

@end
