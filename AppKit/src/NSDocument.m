// SPDX-License-Identifier: MIT
#import <AppKit/NSDocument.h>
#import <AppKit/NSDocumentController.h>
#import <AppKit/NSWindowController.h>
#import <AppKit/NSSavePanel.h>
#import <AppKit/NSAlert.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSUUID.h>
#import <Foundation/NSFileWrapper.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSError.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSDate.h>
#import <objc/message.h>

#import <objc/runtime.h>
#include <errno.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <unistd.h>
#include <copyfile.h>

char PearsDocumentControllerOwnerKey;
static char PearsDocumentControllersKey;
static char PearsDocumentChangeCountKey;
static char PearsDocumentClosedKey;
static char PearsDocumentSavingKey;
static char PearsDocumentAutosaveUUIDKey;

@interface NSDocument (PearsSavingPrivate)
- (void)_cancelAutosaving;
@end

static NSError *PearsDocumentError(NSInteger code, NSString *description)
{
    return [NSError errorWithDomain:@"NSCocoaErrorDomain" code:code
        userInfo:@{ NSLocalizedDescriptionKey: description }];
}

static BOOL PearsDocumentTypeIsAllowed(NSDocument *document, NSString *type,
    NSSaveOperationType operation)
{
    (void)operation;
    if (type == nil || type.length == 0)
        return NO;
    NSArray *types = [document writableTypesForSaveOperation:operation];
    return [types containsObject:type];
}

static BOOL PearsCopyFileMetadata(NSURL *source, NSURL *destination, NSError **error)
{
    if (copyfile(source.path.fileSystemRepresentation,
            destination.path.fileSystemRepresentation, NULL, COPYFILE_METADATA) == 0)
        return YES;
    if (error != NULL)
        *error = [NSError errorWithDomain:@"NSPOSIXErrorDomain" code:errno
            userInfo:@{ NSLocalizedDescriptionKey:
                @"Could not preserve the existing document metadata." }];
    return NO;
}

static BOOL PearsReplaceFileWrapper(NSFileWrapper *wrapper, NSURL *destination,
    NSURL *originalContentsURL, NSError **error)
{
    NSFileManager *manager = [NSFileManager defaultManager];
    NSString *parent = destination.path.stringByDeletingLastPathComponent;
    NSString *temporaryName = [NSString stringWithFormat:@".%@.pears-%@",
        destination.lastPathComponent, NSUUID.UUID.UUIDString];
    NSURL *temporaryURL = [NSURL fileURLWithPath:
        [parent stringByAppendingPathComponent:temporaryName]];
    NSDictionary *oldAttributes = [manager attributesOfItemAtPath:destination.path
        error:NULL];

    SEL writeSelector = sel_registerName(
        "writeToURL:options:originalContentsURL:error:");
    if (![wrapper respondsToSelector:writeSelector]) {
        if (error != NULL)
            *error = PearsDocumentError(259, @"The file wrapper cannot be written.");
        return NO;
    }
    BOOL wrote = ((BOOL (*)(id, SEL, id, NSUInteger, id, NSError **))objc_msgSend)(
        wrapper, writeSelector, temporaryURL, 0, originalContentsURL, error);
    if (!wrote) {
        [manager removeItemAtURL:temporaryURL error:NULL];
        return NO;
    }

    if (oldAttributes != nil) {
        if (!PearsCopyFileMetadata(destination, temporaryURL, error) ||
            utimes(temporaryURL.path.fileSystemRepresentation, NULL) != 0) {
            if (error != NULL && *error == nil)
                *error = [NSError errorWithDomain:@"NSPOSIXErrorDomain" code:errno
                    userInfo:@{ NSLocalizedDescriptionKey:
                        @"Could not preserve metadata on the replacement wrapper." }];
            [manager removeItemAtURL:temporaryURL error:NULL];
            return NO;
        }
    }

    if (oldAttributes == nil) {
        if (rename(temporaryURL.path.fileSystemRepresentation,
                destination.path.fileSystemRepresentation) == 0)
            return YES;
        if (error != NULL)
            *error = [NSError errorWithDomain:@"NSPOSIXErrorDomain" code:errno
                userInfo:@{ NSLocalizedDescriptionKey:
                    @"Could not move the completed file wrapper into place." }];
        [manager removeItemAtURL:temporaryURL error:NULL];
        return NO;
    }

    NSURL *resultingURL = nil;
    NSString *replacementBackupName = [NSString stringWithFormat:
        @".%@.replace-backup-%@", destination.lastPathComponent,
            NSUUID.UUID.UUIDString];
    if ([manager replaceItemAtURL:destination withItemAtURL:temporaryURL
            backupItemName:replacementBackupName options:0
            resultingItemURL:&resultingURL error:error]) {
        [manager removeItemAtPath:[parent stringByAppendingPathComponent:
            replacementBackupName] error:NULL];
        if (error != NULL)
            *error = nil;
        return YES;
    }

    // Some filesystems cannot replace package directories with replaceItemAtURL.
    // Keep the original in a sibling backup and restore it if the second rename fails.
    NSString *backupPath = [parent stringByAppendingPathComponent:
        [NSString stringWithFormat:@".%@.backup-%@", destination.lastPathComponent,
            NSUUID.UUID.UUIDString]];
    if (rename(destination.path.fileSystemRepresentation,
            backupPath.fileSystemRepresentation) != 0) {
        [manager removeItemAtURL:temporaryURL error:NULL];
        return NO;
    }
    if (error != NULL)
        *error = nil;
    if (rename(temporaryURL.path.fileSystemRepresentation,
            destination.path.fileSystemRepresentation) == 0) {
        [manager removeItemAtPath:backupPath error:NULL];
        return YES;
    }

    int replacementError = errno;
    BOOL restored = rename(backupPath.fileSystemRepresentation,
        destination.path.fileSystemRepresentation) == 0;
    [manager removeItemAtURL:temporaryURL error:NULL];
    if (error != NULL) {
        *error = [NSError errorWithDomain:@"NSPOSIXErrorDomain" code:replacementError
            userInfo:@{ NSLocalizedDescriptionKey: restored ?
                @"Could not install the new file wrapper; the original was restored." :
                @"Could not install the new file wrapper or restore the original." }];
    }
    return NO;
}

static BOOL PearsAtomicWriteData(NSData *data, NSURL *url, NSError **error)
{
    if (!url.isFileURL || url.path.length == 0) {
        if (error != NULL)
            *error = PearsDocumentError(513, @"A file URL is required.");
        return NO;
    }
    NSString *path = url.path;
    NSString *parent = path.stringByDeletingLastPathComponent;
    NSString *temporary = [parent stringByAppendingPathComponent:
        [NSString stringWithFormat:@".%@.pears-%@", path.lastPathComponent,
            NSUUID.UUID.UUIDString]];
    struct stat oldInfo;
    BOOL hadOld = lstat(path.fileSystemRepresentation, &oldInfo) == 0;
    if (hadOld && !S_ISREG(oldInfo.st_mode)) {
        if (error != NULL)
            *error = PearsDocumentError(513,
                @"A regular data save cannot replace a package or special file.");
        return NO;
    }
    int fd = open(temporary.fileSystemRepresentation,
        O_WRONLY | O_CREAT | O_EXCL, hadOld ? (oldInfo.st_mode & 07777) : 0600);
    if (fd < 0) {
        if (error != NULL)
            *error = [NSError errorWithDomain:@"NSPOSIXErrorDomain" code:errno
                userInfo:@{ NSLocalizedDescriptionKey: @"Could not create a safe-save file." }];
        return NO;
    }
    const uint8_t *bytes = data.bytes;
    NSUInteger remaining = data.length;
    BOOL ok = YES;
    while (remaining > 0) {
        ssize_t written = write(fd, bytes, remaining);
        if (written < 0 && errno == EINTR)
            continue;
        if (written <= 0) {
            ok = NO;
            break;
        }
        bytes += written;
        remaining -= (NSUInteger)written;
    }
    if (ok && fsync(fd) != 0)
        ok = NO;
    int savedErrno = errno;
    if (close(fd) != 0 && ok) {
        ok = NO;
        savedErrno = errno;
    }
    if (ok && hadOld) {
        NSError *metadataError = nil;
        if (!PearsCopyFileMetadata(url, [NSURL fileURLWithPath:temporary],
                &metadataError) ||
            utimes(temporary.fileSystemRepresentation, NULL) != 0) {
            ok = NO;
            savedErrno = metadataError != nil ? (int)metadataError.code : errno;
        }
    }
    if (ok && rename(temporary.fileSystemRepresentation,
            path.fileSystemRepresentation) != 0) {
        ok = NO;
        savedErrno = errno;
    }
    if (!ok) {
        unlink(temporary.fileSystemRepresentation);
        if (error != NULL)
            *error = [NSError errorWithDomain:@"NSPOSIXErrorDomain" code:savedErrno
                userInfo:@{ NSLocalizedDescriptionKey: @"The safe save could not be completed." }];
    }
    return ok;
}

static NSMutableArray *PearsControllers(NSDocument *document)
{
    NSMutableArray *controllers = objc_getAssociatedObject(document,
        &PearsDocumentControllersKey);
    if (controllers == nil) {
        controllers = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(document, &PearsDocumentControllersKey,
            controllers, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return controllers;
}

@implementation NSDocument

+ (BOOL)autosavesInPlace { return NO; }
+ (double)autosavingDelay { return 30.0; }
+ (NSArray *)readableTypes { return @[]; }
+ (NSArray *)writableTypes { return @[]; }

- (BOOL)readFromURL:(NSURL *)url ofType:(NSString *)typeName
{
    return [self readFromURL:url ofType:typeName error:NULL];
}

- (BOOL)writeToURL:(NSURL *)url ofType:(NSString *)typeName
{
    return [self writeToURL:url ofType:typeName error:NULL];
}

- (BOOL)writeToURL:(NSURL *)url ofType:(NSString *)typeName
             error:(NSError **)error
{
    return [self writeToURL:url ofType:typeName
        forSaveOperation:NSSaveOperation originalContentsURL:self.fileURL
        error:error];
}

- (NSArray *)writableTypesForSaveOperation:(NSSaveOperationType)operation
{
    (void)operation;
    return [[self class] writableTypes];
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        (void)PearsControllers(self);
        objc_setAssociatedObject(self, &PearsDocumentChangeCountKey, @0,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsDocumentClosedKey, @NO,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

- (instancetype)initWithType:(NSString *)typeName error:(NSError **)error
{
    self = [self init];
    if (self != nil)
        self.fileType = typeName;
    if (error != NULL)
        *error = nil;
    return self;
}

- (instancetype)initWithContentsOfURL:(NSURL *)url ofType:(NSString *)typeName
{
    return [self initWithContentsOfURL:url ofType:typeName error:NULL];
}

- (instancetype)initWithContentsOfURL:(NSURL *)url ofType:(NSString *)typeName
                                error:(NSError **)error
{
    self = [self initWithType:typeName error:error];
    if (self == nil)
        return nil;
    if (![self readFromURL:url ofType:typeName error:error]) {
        return nil;
    }
    self.fileURL = url;
    _fileModificationDate = [NSDate date];
    return self;
}

- (BOOL)readFromURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error
{
    if (url != nil && url.isFileURL &&
        ([[self class] readableTypes].count == 0 ||
            [[[self class] readableTypes] containsObject:typeName])) {
        NSData *data = [NSData dataWithContentsOfURL:url options:0 error:error];
        SEL selector = sel_registerName("readFromData:ofType:error:");
        if (data != nil && [self respondsToSelector:selector]) {
            BOOL read = ((BOOL (*)(id, SEL, id, id, NSError **))objc_msgSend)(
                self, selector, data, typeName, error);
            if (read && error != NULL)
                *error = nil;
            return read;
        }
        Class wrapperClass = objc_getClass("NSFileWrapper");
        SEL initSelector = sel_registerName("initWithURL:options:error:");
        if (wrapperClass != Nil && [wrapperClass instancesRespondToSelector:initSelector]) {
            id wrapper = ((id (*)(id, SEL, id, NSUInteger, NSError **))objc_msgSend)(
                [wrapperClass alloc], initSelector, url, 0, error);
            SEL wrapperReader = sel_registerName("readFromFileWrapper:ofType:error:");
            if (wrapper != nil && [self respondsToSelector:wrapperReader]) {
                BOOL read = ((BOOL (*)(id, SEL, id, id, NSError **))objc_msgSend)(
                    self, wrapperReader, wrapper, typeName, error);
                if (read && error != NULL)
                    *error = nil;
                return read;
            }
        }
    }
    if (error != NULL)
        *error = PearsDocumentError(259, @"This document type does not implement reading.");
    return NO;
}

- (NSData *)dataOfType:(NSString *)typeName error:(NSError **)error
{
    (void)typeName;
    if (error != NULL)
        *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:259
            userInfo:@{ NSLocalizedDescriptionKey:
                @"This document type does not implement writing." }];
    return nil;
}

- (NSFileWrapper *)fileWrapperOfType:(NSString *)typeName error:(NSError **)error
{
    (void)typeName;
    if (error != NULL)
        *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:259
            userInfo:@{ NSLocalizedDescriptionKey:
                @"This document type does not implement file-wrapper writing." }];
    return nil;
}

- (BOOL)readFromFileWrapper:(NSFileWrapper *)wrapper ofType:(NSString *)typeName
                      error:(NSError **)error
{
    (void)wrapper;
    (void)typeName;
    if (error != NULL)
        *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:259
            userInfo:@{ NSLocalizedDescriptionKey:
                @"This document type does not implement file-wrapper reading." }];
    return NO;
}

- (BOOL)writeToFileWrapper:(NSFileWrapper *)wrapper ofType:(NSString *)typeName
                     error:(NSError **)error
{
    (void)wrapper;
    (void)typeName;
    if (error != NULL)
        *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:259
            userInfo:@{ NSLocalizedDescriptionKey:
                @"This document type does not implement file-wrapper writing." }];
    return NO;
}

- (BOOL)writeToURL:(NSURL *)url ofType:(NSString *)typeName
 forSaveOperation:(NSSaveOperationType)operation
 originalContentsURL:(NSURL *)contentsURL error:(NSError **)error
{
    if (error != NULL)
        *error = nil;
    if (url == nil || !url.isFileURL) {
        if (error != NULL)
            *error = PearsDocumentError(513, @"A file URL is required for saving.");
        return NO;
    }
    if (!PearsDocumentTypeIsAllowed(self, typeName, operation)) {
        if (error != NULL)
            *error = PearsDocumentError(516, @"The document type is not writable for this save operation.");
        return NO;
    }
    NSError *dataError = nil;
    NSData *data = [self dataOfType:typeName error:&dataError];
    BOOL success = NO;
    if (data != nil) {
        success = PearsAtomicWriteData(data, url, error);
    } else {
        NSError *wrapperError = nil;
        NSFileWrapper *wrapper = [self fileWrapperOfType:typeName error:&wrapperError];
        if (wrapper != nil) {
            success = PearsReplaceFileWrapper(wrapper, url, contentsURL, &wrapperError);
        }
        if (error != NULL) {
            *error = success ? nil : (wrapperError ?: dataError ?:
                PearsDocumentError(259, @"The document has no writable representation."));
        }
    }
    if (success && operation != NSSaveToOperation && operation != NSAutosaveOperation)
        self.fileType = typeName;
    return success;
}

- (BOOL)saveToURL:(NSURL *)url ofType:(NSString *)typeName
 forSaveOperation:(NSSaveOperationType)operation error:(NSError **)error
{
    if (error != NULL)
        *error = nil;
    if ([objc_getAssociatedObject(self, &PearsDocumentClosedKey) boolValue]) {
        if (error != NULL)
            *error = PearsDocumentError(257, @"A closed document cannot be saved.");
        return NO;
    }
    if (self.isLocked &&
        (operation == NSSaveOperation || operation == NSAutosaveInPlaceOperation)) {
        if (error != NULL)
            *error = PearsDocumentError(513, @"The document is locked.");
        return NO;
    }
    if (operation == NSAutosaveInPlaceOperation &&
        (self.fileURL == nil || ![self.fileURL isEqual:url])) {
        if (error != NULL)
            *error = PearsDocumentError(4,
                @"An in-place autosave must target the document's current URL.");
        return NO;
    }
    if (url == nil) {
        if (error != NULL)
            *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:4
                userInfo:@{ NSLocalizedDescriptionKey: @"A destination URL is required." }];
        return NO;
    }
    if (![self writeToURL:url ofType:typeName forSaveOperation:operation
        originalContentsURL:self.fileURL error:error])
        return NO;
    if (operation != NSSaveToOperation && operation != NSAutosaveOperation) {
        self.fileURL = url;
        self.fileType = typeName;
        _displayName = nil;
        _fileModificationDate = [NSDate date];
    }
    if (operation != NSSaveToOperation && operation != NSAutosaveOperation)
        objc_setAssociatedObject(self, &PearsDocumentChangeCountKey, @0,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (operation != NSSaveToOperation && operation != NSAutosaveOperation)
        [self _cancelAutosaving];
    return YES;
}

- (void)saveToURL:(NSURL *)url ofType:(NSString *)typeName
 forSaveOperation:(NSSaveOperationType)operation
 completionHandler:(void (^)(BOOL, NSError *))handler
{
    NSError *error = nil;
    BOOL success = [self saveToURL:url ofType:typeName
        forSaveOperation:operation error:&error];
    if (handler != nil)
        handler(success, error);
}

- (void)saveDocumentWithDelegate:(id)delegate didSaveSelector:(SEL)selector
                     contextInfo:(void *)contextInfo
{
    NSError *error = nil;
    BOOL saved = self.fileURL != nil && [self saveToURL:self.fileURL
        ofType:self.fileType forSaveOperation:NSSaveOperation error:&error];
    (void)error;
    if (delegate != nil && selector != NULL && [delegate respondsToSelector:selector])
        ((void (*)(id, SEL, id, BOOL, void *))objc_msgSend)(delegate, selector,
            self, saved, contextInfo);
}

- (void)saveDocument:(id)sender
{
    if (self.fileURL == nil) {
        [self saveDocumentAs:sender];
        return;
    }
    [self saveDocumentWithDelegate:nil didSaveSelector:NULL contextInfo:NULL];
}
- (void)saveDocumentAs:(id)sender
{
    (void)sender;
    NSSavePanel *panel = [NSSavePanel savePanel];
    if (panel == nil)
        return;
    SEL prepare = sel_registerName("prepareSavePanel:");
    if ([self respondsToSelector:prepare] &&
        !((BOOL (*)(id, SEL, id))objc_msgSend)(self, prepare, panel))
        return;
    panel.nameFieldStringValue = self.fileURL.lastPathComponent ?: self.displayName;
    if ([panel respondsToSelector:@selector(requiredFileType)])
        panel.requiredFileType = self.fileType;
    NSInteger result = [panel runModal];
    NSURL *destination = result == 1 ? panel.URL : nil;
    if (destination == nil)
        return;
    NSError *error = nil;
    if ([self saveToURL:destination ofType:self.fileType
        forSaveOperation:NSSaveAsOperation error:&error]) {
        [self scheduleAutosaving];
    }
}
- (void)saveDocumentTo:(id)sender
{
    NSSavePanel *panel = [NSSavePanel savePanel];
    if (panel == nil)
        return;
    SEL prepare = sel_registerName("prepareSavePanel:");
    if ([self respondsToSelector:prepare] &&
        !((BOOL (*)(id, SEL, id))objc_msgSend)(self, prepare, panel))
        return;
    panel.nameFieldStringValue = self.fileURL.lastPathComponent ?: self.displayName;
    if ([panel respondsToSelector:@selector(requiredFileType)])
        panel.requiredFileType = self.fileType;
    if ([panel runModal] != 1 || panel.URL == nil)
        return;
    NSError *error = nil;
    (void)[self saveToURL:panel.URL ofType:self.fileType
        forSaveOperation:NSSaveToOperation error:&error];
}

- (NSURL *)fileURL { return _fileURL; }
- (void)setFileURL:(NSURL *)url { _fileURL = [url copy]; }
- (void)setWindow:(NSWindow *)window { _window = window; }
- (NSString *)fileType { return _fileType; }
- (void)setFileType:(NSString *)type { _fileType = [type copy]; }
- (NSString *)displayName
{
    if (_displayName != nil)
        return _displayName;
    return self.fileName ?: @"Untitled";
}
- (void)setDisplayName:(NSString *)name { _displayName = [name copy]; }
- (NSString *)fileName { return self.fileURL.lastPathComponent; }
- (NSPrintInfo *)printInfo { return _printInfo; }
- (void)setPrintInfo:(NSPrintInfo *)info { _printInfo = info; }
- (NSUndoManager *)undoManager { return _undoManager; }
- (void)setUndoManager:(NSUndoManager *)manager { _undoManager = manager; }
- (BOOL)hasUndoManager { return _docFlags.hasUndoManager; }
- (void)setHasUndoManager:(BOOL)enabled { _docFlags.hasUndoManager = enabled; }
- (BOOL)isDocumentEdited
{
    return [objc_getAssociatedObject(self, &PearsDocumentChangeCountKey)
        integerValue] != 0;
}
- (BOOL)isLocked
{
    if (_appearsLocked != 0)
        return YES;
    if (!self.fileURL.isFileURL)
        return NO;
    struct stat info;
    if (stat(self.fileURL.path.fileSystemRepresentation, &info) != 0)
        return NO;
    return (info.st_mode & (S_IWUSR | S_IWGRP | S_IWOTH)) == 0;
}
- (NSArray *)windowControllers { return [PearsControllers(self) copy]; }
- (NSWindow *)windowForSheet { return _window; }

- (void)addWindowController:(NSWindowController *)controller
{
    if (controller == nil || [PearsControllers(self) indexOfObjectIdenticalTo:controller] != NSNotFound)
        return;
    [PearsControllers(self) addObject:controller];
    if ([controller respondsToSelector:@selector(setDocument:)])
        controller.document = self;
}
- (void)removeWindowController:(NSWindowController *)controller
{
    [PearsControllers(self) removeObjectIdenticalTo:controller];
    if ([controller respondsToSelector:@selector(setDocument:)] && controller.document == self)
        controller.document = nil;
}
- (void)makeWindowControllers { }
- (void)showWindows
{
    for (id controller in self.windowControllers)
        if ([controller respondsToSelector:@selector(showWindow:)])
            [controller showWindow:self];
}
- (void)close
{
    if ([objc_getAssociatedObject(self, &PearsDocumentClosedKey) boolValue])
        return;
    objc_setAssociatedObject(self, &PearsDocumentClosedKey, @YES,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _cancelAutosaving];
    for (id controller in self.windowControllers)
        if ([controller respondsToSelector:@selector(close)])
            [controller close];
    for (id controller in self.windowControllers)
        [self removeWindowController:controller];
    id owner = objc_getAssociatedObject(self, &PearsDocumentControllerOwnerKey);
    if (owner == nil)
        owner = [NSDocumentController sharedDocumentController];
    if ([owner respondsToSelector:@selector(removeDocument:)])
        [owner removeDocument:self];
}
- (void)canCloseDocumentWithDelegate:(id)delegate
    shouldCloseSelector:(SEL)selector contextInfo:(void *)contextInfo
{
    BOOL shouldClose = YES;
    if (self.isDocumentEdited) {
        NSAlert *alert = [[NSAlert alloc] init];
        alert.messageText = @"Do you want to save the changes made to this document?";
        alert.informativeText = self.displayName;
        [alert addButtonWithTitle:@"Save"];
        [alert addButtonWithTitle:@"Cancel"];
        [alert addButtonWithTitle:@"Don't Save"];
        NSInteger response = [alert runModal];
        if (response == NSAlertFirstButtonReturn) {
            if (self.fileURL == nil)
                [self saveDocumentAs:self];
            else {
                NSError *error = nil;
                shouldClose = [self saveToURL:self.fileURL ofType:self.fileType
                    forSaveOperation:NSSaveOperation error:&error];
                if (!shouldClose && error != nil)
                    (void)[self willPresentError:error];
            }
            shouldClose = shouldClose && !self.isDocumentEdited;
        } else {
            shouldClose = response == NSAlertThirdButtonReturn;
        }
    }
    if (delegate != nil && selector != NULL && [delegate respondsToSelector:selector])
        ((void (*)(id, SEL, id, BOOL, void *))objc_msgSend)(delegate, selector,
            self, shouldClose, contextInfo);
}

- (void)_finishCloseReview:(BOOL)shouldClose
{
    if (shouldClose)
        [self close];
}

- (void)_closeReviewDidFinish:(NSDocument *)document shouldClose:(BOOL)shouldClose
    contextInfo:(void *)contextInfo
{
    (void)document;
    (void)contextInfo;
    [self _finishCloseReview:shouldClose];
}

- (void)closeDocument
{
    [self canCloseDocumentWithDelegate:self
        shouldCloseSelector:@selector(_closeReviewDidFinish:shouldClose:contextInfo:)
        contextInfo:NULL];
}
- (BOOL)revertToContentsOfURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error
{
    if ([objc_getAssociatedObject(self, &PearsDocumentClosedKey) boolValue]) {
        if (error != NULL)
            *error = PearsDocumentError(257, @"A closed document cannot be reverted.");
        return NO;
    }
    if (![self readFromURL:url ofType:typeName error:error])
        return NO;
    self.fileURL = url;
    self.fileType = typeName;
    _displayName = nil;
    _fileModificationDate = [NSDate date];
    _mostRecentAutosavingError = nil;
    objc_setAssociatedObject(self, &PearsDocumentChangeCountKey, @0,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _cancelAutosaving];
    return YES;
}
- (void)updateChangeCount:(NSDocumentChangeType)change
{
    NSInteger count = [objc_getAssociatedObject(self,
        &PearsDocumentChangeCountKey) integerValue];
    if (change == NSChangeCleared || change == NSChangeReadOtherContents)
        count = 0;
    else if (change == NSChangeUndone)
        count--;
    else if (change == NSChangeDone)
        count++;
    objc_setAssociatedObject(self, &PearsDocumentChangeCountKey, @(count),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (change == NSChangeDone || change == NSChangeUndone)
        [self scheduleAutosaving];
    else if (change == NSChangeCleared || change == NSChangeReadOtherContents)
        [self _cancelAutosaving];
}
- (NSError *)willPresentError:(NSError *)error
{
    if (error == nil)
        return nil;
    return error;
}

- (void)saveToURL:(NSURL *)url ofType:(NSString *)typeName
    forSaveOperation:(NSSaveOperationType)operation delegate:(id)delegate
    didSaveSelector:(SEL)selector contextInfo:(void *)contextInfo
{
    NSError *error = nil;
    BOOL saved = [self saveToURL:url ofType:typeName
        forSaveOperation:operation error:&error];
    if (delegate != nil && selector != NULL && [delegate respondsToSelector:selector])
        ((void (*)(id, SEL, id, BOOL, void *))objc_msgSend)(delegate, selector,
            self, saved, contextInfo);
}

- (void)autosaveWithImplicitCancellability:(BOOL)cancellable
    completionHandler:(void (^)(BOOL, NSError *))handler
{
    if ([objc_getAssociatedObject(self, &PearsDocumentClosedKey) boolValue]) {
        if (handler != nil)
            handler(NO, PearsDocumentError(257, @"A closed document cannot be autosaved."));
        return;
    }
    if (!self.isDocumentEdited) {
        if (handler != nil)
            handler(YES, nil);
        return;
    }
    if ([objc_getAssociatedObject(self, &PearsDocumentSavingKey) boolValue]) {
        if (handler != nil)
            handler(NO, PearsDocumentError(257, @"An autosave is already in progress."));
        return;
    }
    _autosavingIsImplicitlyCancellable = cancellable;
    objc_setAssociatedObject(self, &PearsDocumentSavingKey, @YES,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSError *error = nil;
    BOOL inPlace = [[self class] autosavesInPlace] && self.fileURL != nil;
    NSURL *destination = inPlace ? self.fileURL : self.autosavedContentsFileURL;
    BOOL saved = destination != nil && [self saveToURL:destination
        ofType:self.fileType forSaveOperation:inPlace ?
            NSAutosaveInPlaceOperation : NSAutosaveOperation error:&error];
    if (!saved && error == nil)
        error = _mostRecentAutosavingError ?: PearsDocumentError(4,
            @"Autosave could not create a destination.");
    objc_setAssociatedObject(self, &PearsDocumentSavingKey, @NO,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _autosavingIsImplicitlyCancellable = NO;
    _mostRecentAutosavingError = saved ? nil : error;
    if (saved && inPlace)
        _fileModificationDate = [NSDate date];
    if (handler != nil)
        handler(saved, error);
}

- (void)autosaveDocumentWithDelegate:(id)delegate
    didAutosaveSelector:(SEL)selector contextInfo:(void *)contextInfo
{
    [self autosaveWithImplicitCancellability:YES completionHandler:^(BOOL saved,
        NSError *error) {
        (void)error;
        if (delegate != nil && selector != NULL && [delegate respondsToSelector:selector])
            ((void (*)(id, SEL, id, BOOL, void *))objc_msgSend)(delegate, selector,
                self, saved, contextInfo);
    }];
}

- (void)scheduleAutosaving
{
    if ([objc_getAssociatedObject(self, &PearsDocumentSavingKey) boolValue])
        return;
    if (_autosavingTimer != nil) {
        [_autosavingTimer invalidate];
        _autosavingTimer = nil;
    }
    if (!self.isDocumentEdited ||
        [objc_getAssociatedObject(self, &PearsDocumentClosedKey) boolValue])
        return;
    Class timerClass = objc_getClass("NSTimer");
    SEL factory = sel_registerName("scheduledTimerWithTimeInterval:target:selector:userInfo:repeats:");
    if (timerClass == Nil || ![timerClass respondsToSelector:factory])
        return;
    double delay = [[self class] autosavingDelay];
    if (!(delay > 0.0))
        delay = 30.0;
    _autosavingTimer = ((id (*)(id, SEL, double, id, SEL, id, BOOL))objc_msgSend)(
        timerClass, factory, delay, self, sel_registerName("_performScheduledAutosave"),
        nil, NO);
}

- (void)_cancelAutosaving
{
    if ([_autosavingTimer respondsToSelector:@selector(invalidate)])
        [_autosavingTimer invalidate];
    _autosavingTimer = nil;
}

- (void)_performScheduledAutosave
{
    _autosavingTimer = nil;
    _isAutosavingBecauseOfTimer = YES;
    if (self.isDocumentEdited &&
        ![objc_getAssociatedObject(self, &PearsDocumentClosedKey) boolValue])
        [self autosaveWithImplicitCancellability:YES completionHandler:nil];
    _isAutosavingBecauseOfTimer = NO;
}

- (NSURL *)autosavedContentsFileURL
{
    if (_autosavedContentsFileURL != nil)
        return _autosavedContentsFileURL;
    NSString *identifier = objc_getAssociatedObject(self, &PearsDocumentAutosaveUUIDKey);
    if (identifier == nil) {
        identifier = NSUUID.UUID.UUIDString;
        objc_setAssociatedObject(self, &PearsDocumentAutosaveUUIDKey, identifier,
            OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    NSString *directory = [NSTemporaryDirectory()
        stringByAppendingPathComponent:@"PearsAutosave"];
    NSError *error = nil;
    if (![[NSFileManager defaultManager] createDirectoryAtPath:directory
            withIntermediateDirectories:YES attributes:@{} error:&error]) {
        _mostRecentAutosavingError = error;
        return nil;
    }
    _autosavedContentsFileURL = [NSURL fileURLWithPath:
        [directory stringByAppendingPathComponent:
            [NSString stringWithFormat:@"%@.%@", identifier,
                self.fileType ?: @"document"]]];
    return _autosavedContentsFileURL;
}

- (BOOL)isAutosaving
{
    return [objc_getAssociatedObject(self, &PearsDocumentSavingKey) boolValue];
}

- (BOOL)readFromData:(NSData *)data ofType:(NSString *)typeName error:(NSError **)error
{
    (void)data;
    (void)typeName;
    if (error != NULL)
        *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:259
            userInfo:@{ NSLocalizedDescriptionKey:
                @"This document type does not implement data reading." }];
    return NO;
}

@end
