// SPDX-License-Identifier: MIT
#ifndef PEARS_APPKIT_NSPERSISTENTDOCUMENT_H
#define PEARS_APPKIT_NSPERSISTENTDOCUMENT_H

#import <AppKit/NSDocument.h>

@class NSManagedObjectContext, NSManagedObjectModel, NSMutableDictionary;

@interface NSPersistentDocument : NSDocument {
@private
    NSManagedObjectModel *_managedObjectModel;
    NSManagedObjectContext *_managedObjectContext;
    id _store;
    unsigned long long _pDocFlags;
    NSMutableDictionary *_relatedRequestURLs;
}

@property (retain) NSManagedObjectContext *managedObjectContext;
@property (readonly) NSManagedObjectModel *managedObjectModel;

- (NSString *)persistentStoreTypeForFileType:(NSString *)typeName;
- (BOOL)configurePersistentStoreCoordinatorForURL:(NSURL *)url
    ofType:(NSString *)typeName error:(NSError **)error;
- (BOOL)configurePersistentStoreCoordinatorForURL:(NSURL *)url
    ofType:(NSString *)typeName modelConfiguration:(NSString *)configuration
    storeOptions:(id)options error:(NSError **)error;

@end

#endif
