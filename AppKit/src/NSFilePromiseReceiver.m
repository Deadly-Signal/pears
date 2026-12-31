// SPDX-License-Identifier: MIT
#import <AppKit/NSFilePromiseReceiver.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSOperation.h>
#import <Foundation/NSError.h>

@implementation NSFilePromiseReceiver
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard
{
    NSArray *types = [pasteboard respondsToSelector:@selector(types)] ? [pasteboard types] : nil;
    NSMutableArray *result = [NSMutableArray array];
    for (id type in types) {
        if ([type isKindOfClass:[NSString class]] &&
            ([type rangeOfString:@"file promise" options:NSCaseInsensitiveSearch].location != NSNotFound ||
             [type rangeOfString:@"filepromise" options:NSCaseInsensitiveSearch].location != NSNotFound))
            [result addObject:type];
    }
    return [result copy];
}
- (instancetype)initWithPasteboardPropertyList:(id)propertyList ofType:(NSString *)type
{
    self = [super init];
    if (self != nil) {
        _fileTypes = type != nil ? @[type] : @[];
        if ([propertyList isKindOfClass:[NSDictionary class]]) {
            id name = propertyList[@"NSFilePromiseFilename"];
            if ([name isKindOfClass:[NSString class]])
                _fileNames = @[name];
        }
        if (_fileNames == nil)
            _fileNames = @[];
    }
    return self;
}
- (NSArray *)fileTypes { return _fileTypes; }
- (NSArray *)fileNames { return _fileNames; }
- (void)receivePromisedFilesAtDestination:(NSURL *)destination options:(NSDictionary *)options
                          operationQueue:(NSOperationQueue *)queue
                                  reader:(void (^)(NSURL *, NSError *))reader
{
    (void)options;
    _operationQueue = queue;
    if (destination == nil || reader == nil)
        return;
    // No file-provider transport is available in this implementation. Keep the
    // completion on the caller's requested queue rather than silently dropping it.
    NSError *error = [NSError errorWithDomain:@"NSCocoaErrorDomain" code:4
        userInfo:@{ NSLocalizedDescriptionKey: @"File promise transport is unavailable." }];
    void (^completion)(void) = ^{ reader(nil, error); };
    if (queue != nil && [queue respondsToSelector:@selector(addOperationWithBlock:)])
        [queue addOperationWithBlock:completion];
    else
        completion();
}
@end
