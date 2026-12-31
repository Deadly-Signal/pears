// SPDX-License-Identifier: MIT
#import <AppKit/NSFilePromiseReceiver.h>
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSFilePromiseProvider.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSOperation.h>
#import <Foundation/NSError.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSUUID.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSThread.h>
#import <objc/runtime.h>
#include <unistd.h>

static char NSFilePromiseReceiverRecordsKey;
static char NSFilePromiseReceiverOperationKey;
@interface NSFilePromiseProvider (NSFilePromiseTransportInternal)
- (void)_writePromiseToURL:(NSURL *)url completionHandler:(void (^)(NSError *))completion;
@end

static NSError *NSFilePromiseReceiverError(NSInteger code, NSString *message)
{
    return [NSError errorWithDomain:@"NSCocoaErrorDomain" code:code
        userInfo:@{ NSLocalizedDescriptionKey: message }];
}

static NSString *NSFilePromiseSafeName(NSString *name)
{
    if (![name isKindOfClass:[NSString class]] || name.length == 0) return @"Promised File";
    if ([name isEqualToString:@"."] || [name isEqualToString:@".."] ||
        [name rangeOfString:@"/"].location != NSNotFound ||
        [name rangeOfString:@"\\"].location != NSNotFound)
        return @"Promised File";
    return name;
}

static BOOL NSFilePromiseIdentifierIsValid(NSString *identifier)
{
    if (![identifier hasPrefix:@"org.pearos.file-promise."]) return NO;
    NSString *uuid = [identifier substringFromIndex:
        [@"org.pearos.file-promise." length]];
    return [[NSUUID alloc] initWithUUIDString:uuid] != nil;
}

static NSURL *NSFilePromiseAuthorizedSource(NSDictionary *record, NSError **error)
{
    NSString *identifier = record[@"NSFilePromiseIdentifier"];
    NSString *sourcePath = record[@"NSFilePromiseURL"];
    NSString *rootPath = record[@"NSFilePromiseStagingRoot"];
    if (!NSFilePromiseIdentifierIsValid(identifier) ||
        ![sourcePath isKindOfClass:[NSString class]] ||
        ![rootPath isKindOfClass:[NSString class]]) {
        if (error != NULL) *error = NSFilePromiseReceiverError(4, @"Malformed promised-file handoff.");
        return nil;
    }
    NSString *expectedRoot = [NSTemporaryDirectory() stringByAppendingPathComponent:
        [NSString stringWithFormat:@"NSFilePromise-%u", (unsigned int)getuid()]];
    NSString *expectedPrefix = [identifier stringByAppendingString:@"-"];
    NSString *leaf = [sourcePath lastPathComponent];
    if (![rootPath isEqualToString:expectedRoot] ||
        ![[sourcePath stringByDeletingLastPathComponent] isEqualToString:expectedRoot] ||
        ![leaf hasPrefix:expectedPrefix] || [leaf rangeOfString:@"/"].location != NSNotFound) {
        if (error != NULL) *error = NSFilePromiseReceiverError(4, @"Promised-file staging path is not authorized.");
        return nil;
    }
    NSDictionary *rootAttributes = [[NSFileManager defaultManager]
        attributesOfItemAtPath:expectedRoot error:error];
    NSNumber *owner = rootAttributes[NSFileOwnerAccountID];
    NSNumber *permissions = rootAttributes[NSFilePosixPermissions];
    if (owner.unsignedIntValue != (unsigned int)getuid() ||
        (permissions.unsignedLongValue & 0077) != 0) {
        if (error != NULL) *error = NSFilePromiseReceiverError(4, @"Promised-file staging directory permissions are unsafe.");
        return nil;
    }
    return [NSURL fileURLWithPath:sourcePath];
}

@implementation NSFilePromiseReceiver
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard
{
    NSArray *types = [pasteboard respondsToSelector:@selector(types)] ? [pasteboard types] : nil;
    NSMutableArray *result = [NSMutableArray array];
    for (id type in types) {
        if (![type isKindOfClass:[NSString class]]) continue;
        if ([type isEqualToString:@"com.apple.pasteboard.promised-file-url"] ||
            [type isEqualToString:@"com.apple.pasteboard.promised-file-content-type"] ||
            [type isEqualToString:@"public.file-promise"] ||
            [type rangeOfString:@"file-promise" options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [type rangeOfString:@"file promise" options:NSCaseInsensitiveSearch].location != NSNotFound)
            [result addObject:type];
    }
    return [result copy];
}
- (instancetype)initWithPasteboardPropertyList:(id)propertyList ofType:(NSString *)type
{
    self = [super init];
    if (self != nil) {
        NSArray *incoming = [propertyList isKindOfClass:[NSArray class]] ? propertyList :
            ([propertyList isKindOfClass:[NSDictionary class]] &&
                [propertyList[@"NSFilePromises"] isKindOfClass:[NSArray class]]
                ? propertyList[@"NSFilePromises"] : @[propertyList ?: @{}]);
        NSMutableArray *records = [NSMutableArray array];
        NSMutableArray *names = [NSMutableArray array];
        NSMutableArray *types = [NSMutableArray array];
        NSUInteger accepted = MIN(incoming.count, 65);
        for (NSUInteger index = 0; index < accepted; index++) {
            id entry = incoming[index];
            if (![entry isKindOfClass:[NSDictionary class]]) continue;
            id name = entry[@"NSFilePromiseFilename"];
            id fileType = entry[@"NSFilePromiseFileType"];
            [names addObject:NSFilePromiseSafeName(name)];
            [types addObject:[fileType isKindOfClass:[NSString class]] ? fileType :
                (type ?: @"public.data")];
            [records addObject:entry];
        }
        _fileNames = [names copy];
        _fileTypes = [types copy];
        _fileURLs = @[];
        objc_setAssociatedObject(self, &NSFilePromiseReceiverRecordsKey, records,
            OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    return self;
}
- (NSArray *)fileTypes { return _fileTypes; }
- (NSArray *)fileNames { return _fileNames; }
- (void)receivePromisedFilesAtDestination:(NSURL *)destination options:(NSDictionary *)options
                          operationQueue:(NSOperationQueue *)queue
                                  reader:(void (^)(NSURL *, NSError *))reader
{
    _operationQueue = queue;
    if (reader == nil) return;
    __block NSBlockOperation *operation = nil;
    void (^work)(void) = ^{
        NSFileManager *manager = [NSFileManager defaultManager];
        NSError *error = nil;
        if (destination == nil || !destination.isFileURL) {
            reader(nil, NSFilePromiseReceiverError(4, @"The promised-file destination must be a file URL."));
            return;
        }
        if (![manager createDirectoryAtURL:destination withIntermediateDirectories:YES
            attributes:@{} error:&error]) {
            reader(nil, error);
            return;
        }
        NSArray *records = objc_getAssociatedObject(self, &NSFilePromiseReceiverRecordsKey);
        NSUInteger count = MIN(records.count, 64);
        unsigned long long totalSize = 0;
        if (records.count > 64) {
            reader(nil, NSFilePromiseReceiverError(27, @"Too many promised files."));
            return;
        }
        for (NSUInteger index = 0; index < count; index++) {
            if (operation.cancelled) {
                reader(nil, NSFilePromiseReceiverError(3072, @"Promised-file reception was cancelled."));
                return;
            }
            NSString *name = NSFilePromiseSafeName(self->_fileNames[index]);
            NSURL *target = [destination URLByAppendingPathComponent:name];
            NSDictionary *record = records[index];
            id publishedError = record[@"NSFilePromiseError"];
            if ([publishedError isKindOfClass:[NSString class]]) {
                reader(nil, NSFilePromiseReceiverError(4, publishedError));
                continue;
            }
            NSURL *source = NSFilePromiseAuthorizedSource(record, &error);
            if (source == nil) {
                reader(nil, error);
                continue;
            }
            NSDictionary *sourceAttributes = [manager attributesOfItemAtPath:source.path error:&error];
            unsigned long long sourceSize = [sourceAttributes fileSize];
            totalSize += sourceSize;
            if (sourceAttributes == nil ||
                [sourceAttributes[NSFileType] isEqualToString:NSFileTypeSymbolicLink] ||
                ![sourceAttributes[NSFileType] isEqualToString:NSFileTypeRegular] ||
                sourceSize > (512ULL * 1024ULL * 1024ULL) ||
                totalSize > (512ULL * 1024ULL * 1024ULL)) {
                reader(nil, error ?: NSFilePromiseReceiverError(27, @"Promised file exceeds the 512 MiB transport limit."));
                [manager removeItemAtURL:source error:NULL];
                continue;
            }
            BOOL overwrite = [options[@"NSFilePromiseOverwrite"] boolValue];
            BOOL exists = [manager fileExistsAtPath:target.path];
            if (exists && !overwrite) {
                reader(nil, NSFilePromiseReceiverError(516, @"The promised-file destination already exists."));
                [manager removeItemAtURL:source error:NULL];
                continue;
            }
            NSURL *stagedTarget = [target URLByAppendingPathExtension:
                [NSString stringWithFormat:@"promise-%p", self]];
            if (![manager copyItemAtURL:source toURL:stagedTarget error:&error]) {
                reader(nil, error);
                [manager removeItemAtURL:source error:NULL];
                continue;
            }
            BOOL installed = exists
                ? [manager replaceItemAtURL:target withItemAtURL:stagedTarget
                    backupItemName:@"" options:0 resultingItemURL:NULL error:&error]
                : [manager moveItemAtURL:stagedTarget toURL:target error:&error];
            if (!installed) {
                [manager removeItemAtURL:stagedTarget error:nil];
                [manager removeItemAtURL:source error:NULL];
                reader(nil, error);
                continue;
            }
            [manager removeItemAtURL:source error:NULL];
            reader(target, nil);
        }
    };
    operation = [NSBlockOperation blockOperationWithBlock:work];
    objc_setAssociatedObject(self, &NSFilePromiseReceiverOperationKey, operation,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (queue != nil) [queue addOperation:operation];
    else [operation start];
}
@end
