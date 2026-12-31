// SPDX-License-Identifier: MIT
#import <AppKit/NSPersistentUIStorageServiceListener.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSBundle.h>
#import <objc/message.h>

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
- (void)activate
{
    @synchronized (self) {
        if (_listener != nil) return;
        // TODO: Activation requires Tahoe's verified Mach service name,
        // exported remote-object protocol, and interface configuration. Keep
        // the listener inactive rather than publishing an untyped endpoint.
    }
}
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
- (void)flushAllServicesImmediately
{
    for (id connection in [self _activeConnections]) {
        SEL selector = @selector(flushImmediately);
        if ([connection respondsToSelector:selector])
            ((void (*)(id, SEL))objc_msgSend)(connection, selector);
        else if ([connection respondsToSelector:@selector(flushAllServicesImmediately)])
            ((void (*)(id, SEL))objc_msgSend)(connection, @selector(flushAllServicesImmediately));
    }
}
// TODO: Resolve non-current ASNs after measuring the private LaunchServices
// mapper's input lifetime and returned URL ownership contract.
- (NSURL *)persistentStateDirectoryURLForASN:(struct __LSASN *)asn { (void)asn; return nil; }
- (NSURL *)savedApplicationStateDirectoryURL
{
    id bundle = [NSBundle mainBundle];
    NSString *identifier = [bundle respondsToSelector:@selector(bundleIdentifier)]
        ? [bundle bundleIdentifier] : nil;
    if (![identifier isKindOfClass:[NSString class]] || [identifier length] == 0) return nil;
    SEL expandTilde = NSSelectorFromString(@"stringByExpandingTildeInPath");
    SEL appendExtension = NSSelectorFromString(@"stringByAppendingPathExtension:");
    SEL appendComponent = NSSelectorFromString(@"stringByAppendingPathComponent:");
    NSString *path = ((id (*)(id, SEL))objc_msgSend)(@"~/Library/Saved Application State", expandTilde);
    NSString *component = ((id (*)(id, SEL, id))objc_msgSend)(identifier, appendExtension, @"savedState");
    path = ((id (*)(id, SEL, id))objc_msgSend)(path, appendComponent, component);
    return [NSURL fileURLWithPath:path isDirectory:YES];
}
- (signed char)setUpConnection:(id)connection
{
    if (connection == nil) return 0;
    // Refuse connections until the private exported protocol and application URL
    // mapping are known; accepting an untyped connection would be unsafe.
    return 0;
}
@end
