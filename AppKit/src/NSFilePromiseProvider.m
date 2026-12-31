// SPDX-License-Identifier: MIT
#import <AppKit/NSFilePromiseProvider.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSOperation.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSUUID.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSError.h>
#import <Foundation/NSThread.h>
#import <objc/runtime.h>
#include <unistd.h>

static char NSFilePromiseProviderPasteboardKey;
static char NSFilePromiseProviderIdentifierKey;
static char NSFilePromiseProviderStagedURLKey;

static NSString *NSFilePromiseIdentifier(id provider)
{
    NSString *identifier = objc_getAssociatedObject(provider, &NSFilePromiseProviderIdentifierKey);
    if (identifier == nil) {
        identifier = [NSString stringWithFormat:@"org.pearos.file-promise.%@",
            [[[NSUUID alloc] init] UUIDString]];
        objc_setAssociatedObject(provider, &NSFilePromiseProviderIdentifierKey, identifier,
            OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    return identifier;
}

static NSURL *NSFilePromiseStagingDirectory(void)
{
    NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:
        [NSString stringWithFormat:@"NSFilePromise-%u", (unsigned int)getuid()]];
    NSError *error = nil;
    if (![[NSFileManager defaultManager] createDirectoryAtPath:directory
        withIntermediateDirectories:YES attributes:@{ NSFilePosixPermissions: @0700 } error:&error]) return nil;
    NSDictionary *attributes = [[NSFileManager defaultManager]
        attributesOfItemAtPath:directory error:&error];
    if ([attributes[NSFileOwnerAccountID] unsignedIntValue] != (unsigned int)getuid() ||
        ([attributes[NSFilePosixPermissions] unsignedLongValue] & 0077) != 0) return nil;
    return [NSURL fileURLWithPath:directory isDirectory:YES];
}

static NSError *NSFilePromiseError(NSString *message)
{
    return [NSError errorWithDomain:@"NSCocoaErrorDomain" code:4
        userInfo:@{ NSLocalizedDescriptionKey: message }];
}

@implementation NSFilePromiseProvider
- (instancetype)initWithFileType:(NSString *)type delegate:(id<NSFilePromiseProviderDelegate>)delegate
{
    self = [super init];
    if (self != nil) {
        _fileType = [type copy];
        _delegate = delegate;
    }
    return self;
}
- (NSString *)fileType { return _fileType; }
- (void)setFileType:(NSString *)type { _fileType = [type copy]; }
- (id<NSFilePromiseProviderDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSFilePromiseProviderDelegate>)delegate { _delegate = delegate; }
- (id)userInfo { return _userInfo; }
- (void)setUserInfo:(id)value { _userInfo = value; }
- (NSArray *)writableTypesForPasteboard:(NSPasteboard *)pasteboard
{
    (void)pasteboard;
    return _fileType != nil ? @[@"com.apple.pasteboard.promised-file-url",
        @"com.apple.pasteboard.promised-file-name",
        @"com.apple.pasteboard.promised-file-content-type", _fileType] : @[];
}
- (unsigned long long)writingOptionsForType:(NSString *)type pasteboard:(NSPasteboard *)pasteboard
{
    (void)type;
    (void)pasteboard;
    return 0;
}
- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard
{
    if (pasteboard == nil || _fileType == nil) return NO;
    objc_setAssociatedObject(self, &NSFilePromiseProviderPasteboardKey, pasteboard,
        OBJC_ASSOCIATION_ASSIGN);
    if ([pasteboard respondsToSelector:@selector(declareTypes:owner:)])
        [pasteboard declareTypes:@[@"com.apple.pasteboard.promised-file-url",
            @"com.apple.pasteboard.promised-file-name",
            @"com.apple.pasteboard.promised-file-content-type", _fileType] owner:self];
    return YES;
}
- (void)pasteboard:(NSPasteboard *)pasteboard item:(id)item provideDataForType:(NSString *)type
{
    (void)item;
    if (pasteboard == nil || _fileType == nil ||
        (![type isEqualToString:_fileType] &&
         ![type isEqualToString:@"com.apple.pasteboard.promised-file-url"] &&
         ![type isEqualToString:@"com.apple.pasteboard.promised-file-name"] &&
         ![type isEqualToString:@"com.apple.pasteboard.promised-file-content-type"])) return;
    id delegate = self.delegate;
    NSString *name = @"Promised File";
    SEL nameSelector = @selector(filePromiseProvider:fileNameForType:);
    if ([delegate respondsToSelector:nameSelector]) {
        NSString *(*nameFunction)(id, SEL, id, id) = (void *)[delegate methodForSelector:nameSelector];
        name = nameFunction(delegate, nameSelector, self, _fileType);
    }
    if (![name isKindOfClass:[NSString class]] || name.length == 0) name = @"Promised File";
    NSString *identifier = NSFilePromiseIdentifier(self);
    NSURL *stagedURL = objc_getAssociatedObject(self, &NSFilePromiseProviderStagedURLKey);
    NSError *stageError = nil;
    if (stagedURL == nil) {
        NSURL *root = NSFilePromiseStagingDirectory();
        NSString *safeName = [name lastPathComponent];
        if ([safeName isEqualToString:@"."] || [safeName isEqualToString:@".."] ||
            [safeName rangeOfString:@"/"].location != NSNotFound || safeName.length == 0)
            safeName = @"Promised File";
        NSString *leaf = [NSString stringWithFormat:@"%@-%@", identifier, safeName];
        stagedURL = [root URLByAppendingPathComponent:leaf];
        if (root == nil || stagedURL == nil ||
            ![self _writePromiseToURL:stagedURL error:&stageError]) {
            NSDictionary *failedPayload = @{
                @"NSFilePromiseFilename": safeName,
                @"NSFilePromiseFileType": _fileType,
                @"NSFilePromiseIdentifier": identifier,
                @"NSFilePromiseError": stageError.localizedDescription ?: @"Promise staging failed."
            };
            [pasteboard setPropertyList:failedPayload forType:type];
            return;
        }
        objc_setAssociatedObject(self, &NSFilePromiseProviderStagedURLKey, stagedURL,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSDictionary *payload = @{
        @"NSFilePromiseFilename": name,
        @"NSFilePromiseFileType": _fileType,
        @"NSFilePromiseIdentifier": identifier,
        @"NSFilePromiseURL": stagedURL.path,
        @"NSFilePromiseStagingRoot": stagedURL.URLByDeletingLastPathComponent.path
    };
    [pasteboard setPropertyList:payload forType:type];
}

// Staging happens before the property list crosses a process boundary. The
// delegate writes a unique partial file which is atomically renamed on success.
- (BOOL)_writePromiseToURL:(NSURL *)url error:(NSError **)outError
{
    id delegate = self.delegate;
    if (![delegate respondsToSelector:@selector(filePromiseProvider:writePromiseToURL:completionHandler:)]) {
        if (outError != NULL) *outError = NSFilePromiseError(@"File promise provider delegate cannot write the promised file.");
        return NO;
    }
    NSFileManager *manager = [NSFileManager defaultManager];
    NSURL *partialURL = [url URLByAppendingPathExtension:@"partial"];
    [manager removeItemAtURL:partialURL error:NULL];
    NSOperationQueue *queue = [delegate respondsToSelector:@selector(operationQueueForFilePromiseProvider:)]
        ? [delegate operationQueueForFilePromiseProvider:self] : nil;
    dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
    __block NSError *writeError = nil;
    void (^invoke)(void) = ^{
        [delegate filePromiseProvider:self writePromiseToURL:partialURL completionHandler:^(NSError *error) {
            writeError = error;
            dispatch_semaphore_signal(semaphore);
        }];
    };
    BOOL alreadyOnQueue = queue == nil || queue == [NSOperationQueue currentQueue] ||
        (queue == [NSOperationQueue mainQueue] && [NSThread isMainThread]);
    if (alreadyOnQueue) invoke();
    else [queue addOperationWithBlock:invoke];
    dispatch_semaphore_wait(semaphore, DISPATCH_TIME_FOREVER);
    NSDictionary *attributes = writeError == nil
        ? [manager attributesOfItemAtPath:partialURL.path error:&writeError] : nil;
    if (writeError == nil && [attributes fileSize] > (512ULL * 1024ULL * 1024ULL))
        writeError = NSFilePromiseError(@"Promised file exceeds the 512 MiB transport limit.");
    if (writeError == nil && ![manager moveItemAtURL:partialURL toURL:url error:&writeError]) {
        // The delegate's partial output is never published at the final path.
    }
    if (writeError != nil) [manager removeItemAtURL:partialURL error:NULL];
    if (outError != NULL) *outError = writeError;
    return writeError == nil;
}

// Internal entry point used by NSFilePromiseReceiver; delegate work is queued
// on the delegate-selected queue and completion is always delivered once.
- (void)_writePromiseToURL:(NSURL *)url completionHandler:(void (^)(NSError *))completion
{
    NSError *error = nil;
    [self _writePromiseToURL:url error:&error];
    completion(error);
}
@end
