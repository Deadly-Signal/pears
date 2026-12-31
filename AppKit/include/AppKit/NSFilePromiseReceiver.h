// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>

@class NSPasteboard;
@class NSPasteboardItem;
@class NSOperationQueue;
@class NSURL;
@class NSDictionary;
@class NSError;

@interface NSFilePromiseReceiver : NSObject {
@private
    NSPasteboard *_pasteboard;
    NSPasteboardItem *_pasteboardItem;
    NSArray *_fileTypes;
    NSArray *_reservedA;
    NSArray *_fileNames;
    NSArray *_fileURLs;
    NSOperationQueue *_operationQueue;
    long long _promiseType;
    id _readerBlock;
    struct { unsigned int usesFileCoordination:1; unsigned int registered:1; unsigned int reserved:30; } _flags;
}
@property (readonly, copy) NSArray *fileTypes;
@property (readonly, copy) NSArray *fileNames;
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard;
- (instancetype)initWithPasteboardPropertyList:(id)propertyList ofType:(NSString *)type;
- (void)receivePromisedFilesAtDestination:(NSURL *)destination options:(NSDictionary *)options operationQueue:(NSOperationQueue *)operationQueue reader:(void (^)(NSURL *fileURL, NSError *error))reader;
@end
