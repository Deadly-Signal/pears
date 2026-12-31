// SPDX-License-Identifier: MIT
#import <AppKit/NSPersistentUIStorageServiceListener.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSURL.h>

@implementation _NSPersistentUIStorageServiceListener
+ (instancetype)sharedListener {
    static _NSPersistentUIStorageServiceListener *listener;
    @synchronized ([_NSPersistentUIStorageServiceListener class]) {
        if (listener == nil) listener = [[self alloc] init];
    }
    return listener;
}
- (instancetype)init {
    self = [super init];
    if (self) _activeConnectionByURL = [[NSMutableDictionary alloc] init];
    return self;
}
// TODO: Construct and resume the private persistent-UI XPC listener.
- (void)activate {}
- (void)invalidate {
    @synchronized (self) { [_activeConnectionByURL removeAllObjects]; _listener = nil; }
}
- (signed char)listener:(id)listener shouldAcceptNewConnection:(id)connection {
    (void)listener;
    return [self setUpConnection:connection];
}
- (id)_activeConnectionForURL:(NSURL *)url {
    if (url == nil) return nil;
    @synchronized (self) { return [_activeConnectionByURL objectForKey:url]; }
}
- (NSArray *)_activeConnections {
    @synchronized (self) { return [_activeConnectionByURL allValues]; }
}
- (void)_addActiveConnection:(id)connection forURL:(NSURL *)url {
    if (connection == nil || url == nil) return;
    @synchronized (self) { [_activeConnectionByURL setObject:connection forKey:url]; }
}
- (void)_removeConnectionIfActive:(id)connection forURL:(NSURL *)url {
    if (url == nil) return;
    @synchronized (self) {
        if ([_activeConnectionByURL objectForKey:url] == connection)
            [_activeConnectionByURL removeObjectForKey:url];
    }
}
// TODO: Forward flush requests to every active persistent-UI service connection.
- (void)flushAllServicesImmediately {}
// TODO: Resolve the application state path through the LaunchServices directory mapper.
- (NSURL *)persistentStateDirectoryURLForASN:(struct __LSASN *)asn { (void)asn; return nil; }
- (NSURL *)savedApplicationStateDirectoryURL { return nil; }
- (signed char)setUpConnection:(id)connection { (void)connection; return 0; }
@end
