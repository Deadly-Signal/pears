// SPDX-License-Identifier: MIT
#import <AppKit/NSFilePromiseProvider.h>
#import <AppKit/NSFilePromiseReceiver.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSData.h>
#import <Foundation/NSError.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSOperation.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSUUID.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#include <unistd.h>

@interface NSFilePromiseProvider (TransportFixture)
- (void)_writePromiseToURL:(NSURL *)url completionHandler:(void (^)(NSError *))completion;
@end

@interface PromiseFixtureDelegate : NSObject <NSFilePromiseProviderDelegate>
@property (strong) NSOperationQueue *queue;
@property (strong) NSString *filename;
@end

@implementation PromiseFixtureDelegate
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _queue = [[NSOperationQueue alloc] init];
        _queue.maxConcurrentOperationCount = 1;
        _filename = @"fixture.txt";
    }
    return self;
}
- (NSOperationQueue *)operationQueueForFilePromiseProvider:(id)provider
{
    (void)provider;
    return _queue;
}
- (NSString *)filePromiseProvider:(id)provider fileNameForType:(NSString *)type
{
    (void)provider;
    (void)type;
    return _filename;
}
- (void)filePromiseProvider:(id)provider writePromiseToURL:(NSURL *)url
          completionHandler:(void (^)(NSError *))completionHandler
{
    (void)provider;
    NSData *data = [_filename dataUsingEncoding:NSUTF8StringEncoding];
    BOOL ok = [data writeToURL:url atomically:YES];
    NSError *error = ok ? nil :
        [NSError errorWithDomain:@"NSCocoaErrorDomain" code:4 userInfo:@{}];
    completionHandler(error);
}
@end

static NSDictionary *PromiseRecord(NSString *identifier, NSString *name, NSString *path)
{
    return @{
        @"NSFilePromiseFilename": name,
        @"NSFilePromiseFileType": @"public.data",
        @"NSFilePromiseIdentifier": identifier,
        @"NSFilePromiseURL": path,
        @"NSFilePromiseStagingRoot": [path stringByDeletingLastPathComponent]
    };
}

static BOOL WritePromise(NSFilePromiseProvider *provider, NSURL *url)
{
    dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
    __block BOOL success = NO;
    [provider _writePromiseToURL:url completionHandler:^(NSError *error) {
        success = error == nil;
        dispatch_semaphore_signal(semaphore);
    }];
    dispatch_semaphore_wait(semaphore, DISPATCH_TIME_FOREVER);
    return success;
}

int main(void)
{
    NSFileManager *manager = [NSFileManager defaultManager];
    NSString *stageRoot = [NSTemporaryDirectory() stringByAppendingPathComponent:
        [NSString stringWithFormat:@"NSFilePromise-%u", (unsigned int)getuid()]];
    NSError *error = nil;
    if (![manager createDirectoryAtPath:stageRoot withIntermediateDirectories:YES
        attributes:@{NSFilePosixPermissions: @0700} error:&error]) return 1;

    PromiseFixtureDelegate *delegate = [[PromiseFixtureDelegate alloc] init];
    NSFilePromiseProvider *provider =
        [[NSFilePromiseProvider alloc] initWithFileType:@"public.data" delegate:delegate];
    NSString *firstID = [@"org.pearos.file-promise."
        stringByAppendingString:[[[NSUUID alloc] init] UUIDString]];
    NSString *secondID = [@"org.pearos.file-promise."
        stringByAppendingString:[[[NSUUID alloc] init] UUIDString]];
    NSString *firstName = [firstID stringByAppendingString:@"-first.txt"];
    NSString *secondName = [secondID stringByAppendingString:@"-second.txt"];
    NSURL *firstURL = [NSURL fileURLWithPath:[stageRoot stringByAppendingPathComponent:firstName]];
    NSURL *secondURL = [NSURL fileURLWithPath:[stageRoot stringByAppendingPathComponent:secondName]];
    if (!WritePromise(provider, firstURL)) return 2;
    delegate.filename = @"second.txt";
    if (!WritePromise(provider, secondURL)) return 3;

    NSArray *records = @[
        PromiseRecord(firstID, @"../unsafe/first.txt", firstURL.path),
        PromiseRecord(secondID, @"second.txt", secondURL.path)
    ];
    NSFilePromiseReceiver *receiver =
        [[NSFilePromiseReceiver alloc] initWithPasteboardPropertyList:records
            ofType:@"com.apple.pasteboard.promised-file-url"];
    NSString *destinationPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
        [NSString stringWithFormat:@"file-promise-test-%@", [[[NSUUID alloc] init] UUIDString]]];
    NSURL *destination = [NSURL fileURLWithPath:destinationPath isDirectory:YES];
    NSOperationQueue *receiverQueue = [[NSOperationQueue alloc] init];
    __block NSUInteger completions = 0;
    __block BOOL deliveredOnQueue = YES;
    __block BOOL firstSuccess = NO;
    __block BOOL secondSuccess = NO;
    [receiver receivePromisedFilesAtDestination:destination options:@{}
        operationQueue:receiverQueue reader:^(NSURL *fileURL, NSError *readError) {
            deliveredOnQueue = deliveredOnQueue && [NSOperationQueue currentQueue] == receiverQueue;
            completions++;
            if (fileURL != nil && readError == nil) {
                firstSuccess |= [fileURL.lastPathComponent isEqualToString:@"Promised File"];
                secondSuccess |= [fileURL.lastPathComponent isEqualToString:@"second.txt"];
            }
        }];
    [receiverQueue waitUntilAllOperationsAreFinished];
    BOOL initialPass = completions == 2 && firstSuccess && secondSuccess && deliveredOnQueue &&
        [receiver.fileNames containsObject:@"Promised File"] &&
        ![manager fileExistsAtPath:firstURL.path] && ![manager fileExistsAtPath:secondURL.path];

    NSDictionary *missing = PromiseRecord(firstID, @"missing.txt",
        [stageRoot stringByAppendingPathComponent:[firstID stringByAppendingString:@"-missing.txt"]]);
    NSFilePromiseReceiver *missingReceiver =
        [[NSFilePromiseReceiver alloc] initWithPasteboardPropertyList:@[missing]
            ofType:@"com.apple.pasteboard.promised-file-url"];
    __block BOOL missingError = NO;
    [missingReceiver receivePromisedFilesAtDestination:destination options:@{}
        operationQueue:receiverQueue reader:^(NSURL *fileURL, NSError *readError) {
            missingError = fileURL == nil && readError != nil;
        }];
    [receiverQueue waitUntilAllOperationsAreFinished];

    NSError *cleanupError = nil;
    [manager removeItemAtURL:destination error:&cleanupError];
    NSString *collisionID = [@"org.pearos.file-promise."
        stringByAppendingString:[[[NSUUID alloc] init] UUIDString]];
    NSString *collisionPath = [stageRoot stringByAppendingPathComponent:
        [collisionID stringByAppendingString:@"-collision.txt"]];
    [[@"incoming" dataUsingEncoding:NSUTF8StringEncoding] writeToFile:collisionPath atomically:YES];
    [manager createDirectoryAtURL:destination withIntermediateDirectories:YES
        attributes:@{} error:&cleanupError];
    NSURL *collisionTarget = [destination URLByAppendingPathComponent:@"collision.txt"];
    [[@"existing" dataUsingEncoding:NSUTF8StringEncoding] writeToURL:collisionTarget atomically:YES];
    NSFilePromiseReceiver *collisionReceiver =
        [[NSFilePromiseReceiver alloc] initWithPasteboardPropertyList:
            @[PromiseRecord(collisionID, @"collision.txt", collisionPath)]
            ofType:@"com.apple.pasteboard.promised-file-url"];
    __block BOOL collisionRejected = NO;
    [collisionReceiver receivePromisedFilesAtDestination:destination options:@{}
        operationQueue:receiverQueue reader:^(NSURL *fileURL, NSError *readError) {
            collisionRejected = fileURL == nil && readError != nil;
        }];
    [receiverQueue waitUntilAllOperationsAreFinished];
    [manager removeItemAtURL:destination error:&cleanupError];
    NSString *overwriteID = [@"org.pearos.file-promise."
        stringByAppendingString:[[[NSUUID alloc] init] UUIDString]];
    NSString *overwritePath = [stageRoot stringByAppendingPathComponent:
        [overwriteID stringByAppendingString:@"-overwrite.txt"]];
    NSData *replacement = [@"replacement" dataUsingEncoding:NSUTF8StringEncoding];
    [replacement writeToFile:overwritePath atomically:YES];
    NSURL *overwriteTarget = [destination URLByAppendingPathComponent:@"second.txt"];
    [@"old" writeToFile:overwriteTarget.path atomically:YES
        encoding:NSUTF8StringEncoding error:&error];
    NSFilePromiseReceiver *overwriteReceiver =
        [[NSFilePromiseReceiver alloc] initWithPasteboardPropertyList:
            @[PromiseRecord(overwriteID, @"second.txt", overwritePath)]
            ofType:@"com.apple.pasteboard.promised-file-url"];
    __block BOOL overwriteSucceeded = NO;
    [overwriteReceiver receivePromisedFilesAtDestination:destination
        options:@{@"NSFilePromiseOverwrite": @YES} operationQueue:receiverQueue
        reader:^(NSURL *fileURL, NSError *readError) {
            overwriteSucceeded = fileURL != nil && readError == nil &&
                [manager fileExistsAtPath:fileURL.path];
        }];
    [receiverQueue waitUntilAllOperationsAreFinished];
    [manager removeItemAtURL:destination error:&cleanupError];
    [manager removeItemAtPath:stageRoot error:&cleanupError];
    return initialPass && collisionRejected && missingError && overwriteSucceeded &&
        ![manager fileExistsAtPath:destinationPath] ? 0 : 4;
}
