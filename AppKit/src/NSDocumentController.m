// SPDX-License-Identifier: MIT
#import <AppKit/NSDocumentController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSURL.h>
#import <AppKit/NSDocument.h>
#import <objc/runtime.h>

static char PearsDocumentControllerDocumentsKey;
static NSDocumentController *PearsSharedDocumentController;

// TODO: Match Tahoe's document ordering and thread-affinity rules for concurrent
// opens; this compact registry currently serializes only singleton creation.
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
    return [PearsDocumentsForController(self) copy];
}

- (NSDocument *)currentDocument
{
    return PearsDocumentsForController(self).lastObject;
}

- (NSDocument *)documentForURL:(NSURL *)url
{
    if (url == nil)
        return nil;

    // Search newest registrations first, matching the controller's current-document
    // ordering while comparing URLs by value rather than object identity.
    NSArray *documents = PearsDocumentsForController(self);
    for (NSDocument *document in [documents reverseObjectEnumerator]) {
        NSURL *documentURL = document.fileURL;
        if (documentURL != nil && [documentURL isEqual:url])
            return document;
    }
    return nil;
}

- (void)addDocument:(NSDocument *)document
{
    if (document == nil)
        return;
    NSMutableArray *documents = PearsDocumentsForController(self);
    NSUInteger existingIndex = [documents indexOfObjectIdenticalTo:document];
    if (existingIndex == NSNotFound)
        [documents addObject:document];
    else if (existingIndex + 1 != documents.count) {
        [documents removeObjectAtIndex:existingIndex];
        [documents addObject:document];
    }
}

- (void)removeDocument:(NSDocument *)document
{
    if (document == nil)
        return;
    [PearsDocumentsForController(self) removeObjectIdenticalTo:document];
}

@end
