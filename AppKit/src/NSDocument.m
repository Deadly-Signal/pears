// SPDX-License-Identifier: MIT
#import <AppKit/NSDocument.h>
#import <AppKit/NSDocumentController.h>
#import <AppKit/NSWindowController.h>
#import <AppKit/NSSavePanel.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSFileWrapper.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSError.h>
#import <objc/message.h>

#import <objc/runtime.h>

char PearsDocumentControllerOwnerKey;
static char PearsDocumentControllersKey;
static char PearsDocumentChangeCountKey;
static char PearsDocumentClosedKey;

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
    // TODO: implement the operation-specific type filtering used by AppKit.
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
    return self;
}

- (BOOL)readFromURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error
{
    if (url != nil && [url respondsToSelector:@selector(isFileURL)] && url.isFileURL) {
        NSData *data = [NSData dataWithContentsOfURL:url options:0 error:error];
        SEL selector = sel_registerName("readFromData:ofType:error:");
        if (data != nil && [self respondsToSelector:selector])
            return ((BOOL (*)(id, SEL, id, id, NSError **))objc_msgSend)(
                self, selector, data, typeName, error);
        Class wrapperClass = objc_getClass("NSFileWrapper");
        SEL initSelector = sel_registerName("initWithURL:options:error:");
        if (wrapperClass != Nil && [wrapperClass instancesRespondToSelector:initSelector]) {
            id wrapper = ((id (*)(id, SEL, id, NSUInteger, NSError **))objc_msgSend)(
                [wrapperClass alloc], initSelector, url, 0, error);
            SEL wrapperReader = sel_registerName("readFromFileWrapper:ofType:error:");
            if (wrapper != nil && [self respondsToSelector:wrapperReader])
                return ((BOOL (*)(id, SEL, id, id, NSError **))objc_msgSend)(
                    self, wrapperReader, wrapper, typeName, error);
        }
    }
    if (error != NULL)
        *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:259
            userInfo:@{ NSLocalizedDescriptionKey:
                @"This document type does not implement reading." }];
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
    (void)operation;
    (void)contentsURL;
    NSData *data = [self dataOfType:typeName error:error];
    BOOL success = NO;
    if (data != nil) {
        success = [data writeToURL:url options:0 error:error];
    } else {
        NSFileWrapper *wrapper = [self fileWrapperOfType:typeName error:error];
        SEL writeSelector = sel_registerName("writeToURL:options:originalContentsURL:error:");
        if (wrapper != nil && [wrapper respondsToSelector:writeSelector])
            success = ((BOOL (*)(id, SEL, id, NSUInteger, id, NSError **))objc_msgSend)(
                wrapper, writeSelector, url, 0, contentsURL, error);
    }
    if (success)
        self.fileType = typeName;
    return success;
}

- (BOOL)saveToURL:(NSURL *)url ofType:(NSString *)typeName
 forSaveOperation:(NSSaveOperationType)operation error:(NSError **)error
{
    if (url == nil) {
        if (error != NULL)
            *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:4
                userInfo:@{ NSLocalizedDescriptionKey: @"A destination URL is required." }];
        return NO;
    }
    if (![self writeToURL:url ofType:typeName forSaveOperation:operation
        originalContentsURL:self.fileURL error:error])
        return NO;
    self.fileURL = url;
    objc_setAssociatedObject(self, &PearsDocumentChangeCountKey, @0,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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

- (void)saveDocument:(id)sender { (void)sender; [self saveDocumentWithDelegate:nil didSaveSelector:NULL contextInfo:NULL]; }
- (void)saveDocumentAs:(id)sender
{
    (void)sender;
    NSSavePanel *panel = [NSSavePanel savePanel];
    if (panel == nil)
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
- (void)saveDocumentTo:(id)sender { (void)sender; [self saveDocumentAs:sender]; }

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
- (BOOL)isLocked { return _appearsLocked != 0; }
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
    if ([_autosavingTimer respondsToSelector:@selector(invalidate)])
        [_autosavingTimer invalidate];
    _autosavingTimer = nil;
    for (id controller in self.windowControllers)
        if ([controller respondsToSelector:@selector(close)])
            [controller close];
    id owner = objc_getAssociatedObject(self, &PearsDocumentControllerOwnerKey);
    if (owner == nil)
        owner = [NSDocumentController sharedDocumentController];
    if ([owner respondsToSelector:@selector(removeDocument:)])
        [owner removeDocument:self];
}
- (void)closeDocument { [self close]; }
- (BOOL)revertToContentsOfURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error
{
    if (![self readFromURL:url ofType:typeName error:error])
        return NO;
    self.fileURL = url;
    self.fileType = typeName;
    objc_setAssociatedObject(self, &PearsDocumentChangeCountKey, @0,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return YES;
}
- (void)updateChangeCount:(NSDocumentChangeType)change
{
    NSInteger count = [objc_getAssociatedObject(self,
        &PearsDocumentChangeCountKey) integerValue];
    if (change == NSChangeCleared || change == NSChangeReadOtherContents)
        count = 0;
    else if (change == NSChangeUndone)
        count = count > 0 ? count - 1 : 0;
    else
        count++;
    objc_setAssociatedObject(self, &PearsDocumentChangeCountKey, @(count),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self scheduleAutosaving];
}
- (NSError *)willPresentError:(NSError *)error { return error; }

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
    (void)cancellable;
    if (!self.isDocumentEdited || ![[self class] autosavesInPlace]) {
        if (handler != nil)
            handler(YES, nil);
        return;
    }
    NSError *error = nil;
    BOOL saved = self.fileURL != nil && [self saveToURL:self.fileURL
        ofType:self.fileType forSaveOperation:NSAutosaveInPlaceOperation error:&error];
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
    if (_autosavingTimer != nil) {
        [_autosavingTimer invalidate];
        _autosavingTimer = nil;
    }
    if (!self.isDocumentEdited || ![[self class] autosavesInPlace] ||
        self.fileURL == nil ||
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

- (void)_performScheduledAutosave
{
    _autosavingTimer = nil;
    if (self.isDocumentEdited)
        [self autosaveWithImplicitCancellability:YES completionHandler:nil];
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
