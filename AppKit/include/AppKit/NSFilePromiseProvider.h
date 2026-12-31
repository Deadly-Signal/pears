// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>

@class NSURL;
@class NSPasteboard;
@class NSOperationQueue;
@class NSError;

@protocol NSFilePromiseProviderDelegate <NSObject>
@optional
- (NSOperationQueue *)operationQueueForFilePromiseProvider:(id)provider;
- (void)filePromiseProvider:(id)provider writePromiseToURL:(NSURL *)url completionHandler:(void (^)(NSError *error))completionHandler;
@end

@interface NSFilePromiseProvider : NSObject {
@private
    NSString *_fileType;
    NSArray *_reservedA;
    id _reservedB;
    __weak id <NSFilePromiseProviderDelegate> _delegate;
    id _strongDelegate;
    id _userInfo;
    NSURL *_destinationURL;
    struct { unsigned int valid; unsigned int providedItem:1; unsigned int reserved:30; } _flags;
    id _private;
}
- (instancetype)initWithFileType:(NSString *)fileType delegate:(id <NSFilePromiseProviderDelegate>)delegate;
@property (copy) NSString *fileType;
@property (weak) id <NSFilePromiseProviderDelegate> delegate;
@property (retain) id userInfo;
- (NSArray *)writableTypesForPasteboard:(NSPasteboard *)pasteboard;
- (unsigned long long)writingOptionsForType:(NSString *)type pasteboard:(NSPasteboard *)pasteboard;
- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard;
@end
