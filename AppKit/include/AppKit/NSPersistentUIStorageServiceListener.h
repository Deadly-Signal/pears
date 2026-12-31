// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSArray, NSMutableDictionary, NSXPCListener, NSURL;
struct __LSASN;
@interface _NSPersistentUIStorageServiceListener : NSObject {
@private
    NSXPCListener *_listener;
    id _directoryMapper;
    unsigned int _lock;
    NSMutableDictionary *_activeConnectionByURL;
}
+ (instancetype)sharedListener;
- (void)activate;
- (void)invalidate;
- (signed char)listener:(id)listener shouldAcceptNewConnection:(id)connection;
- (id)_activeConnectionForURL:(NSURL *)url;
- (NSArray *)_activeConnections;
- (void)_addActiveConnection:(id)connection forURL:(NSURL *)url;
- (void)_removeConnectionIfActive:(id)connection forURL:(NSURL *)url;
- (void)flushAllServicesImmediately;
- (NSURL *)persistentStateDirectoryURLForASN:(struct __LSASN *)asn;
- (signed char)setUpConnection:(id)connection;
@property (nonatomic, readonly, copy) NSURL *savedApplicationStateDirectoryURL;
@end
