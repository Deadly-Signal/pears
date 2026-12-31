// SPDX-License-Identifier: MIT
#import <AppKit/NSServiceMaster.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSUUID.h>
#import <objc/message.h>
#import <objc/runtime.h>

@implementation NSServiceMaster
+ (id)sharedServiceMaster
{
    static NSServiceMaster *master;
    @synchronized(self) {
        if (master == nil)
            master = [[self alloc] init];
    }
    return master;
}
+ (id)copyServiceForAppIdentifier:(id)identifier messageName:(id)name
{
    if (![identifier isKindOfClass:[NSString class]] ||
        ![name isKindOfClass:[NSString class]] || [name length] == 0)
        return nil;
    NSServiceMaster *master = [self sharedServiceMaster];
    NSArray *objects;
    @synchronized(master) { objects = [master->_localObjects.allValues copy]; }
    SEL bundleSelector = @selector(bundleIdentifier);
    SEL messageSelector = @selector(qualifiedServiceMessage);
    for (id object in objects) {
        if (![object respondsToSelector:bundleSelector] ||
            ![object respondsToSelector:messageSelector])
            continue;
        id (*getBundle)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
        id (*getMessage)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
        if ([getBundle(object, bundleSelector) isEqual:identifier] &&
            [getMessage(object, messageSelector) isEqual:name])
            return object;
    }
    // TODO: Resolve entries not registered in this process via the system service registry.
    return nil;
}
+ (id)copyServiceForUUID:(id)uuid
{
    if (![uuid isKindOfClass:[NSUUID class]]) return nil;
    NSServiceMaster *master = [self sharedServiceMaster];
    NSArray *objects;
    @synchronized(master) { objects = [master->_localObjects.allValues copy]; }
    SEL uuidSelector = @selector(uuid);
    for (id object in objects) {
        if (![object respondsToSelector:uuidSelector]) continue;
        id (*getUUID)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
        if ([getUUID(object, uuidSelector) isEqual:uuid])
            return object;
    }
    // TODO: Resolve UUIDs not registered in this process via the system service registry.
    return nil;
}
+ (id)internalRunService:(id)service pboard:(id)pboard flags:(unsigned long long)flags cancelledHint:(const char *)hint
{
    return [self internalRunService:service pboard:pboard requestingApp:nil flags:flags cancelledHint:hint];
}
+ (id)internalRunService:(id)service pboard:(id)pboard requestingApp:(id)app flags:(unsigned long long)flags cancelledHint:(const char *)hint
{
    (void)flags;
    if (service == nil || pboard == nil || (hint != NULL && hint[0] != '\0'))
        return nil;
    SEL performSelector = @selector(performServiceWithPasteboard:requestor:);
    if ([service respondsToSelector:performSelector]) {
        id (*perform)(id, SEL, id, id) = (id (*)(id, SEL, id, id))objc_msgSend;
        return perform(service, performSelector, pboard, app);
    }
    // TODO: Launch unregistered service objects through the system service IPC endpoint.
    return nil;
}
- (id)init
{
    if ((self = [super init]))
        _localObjects = [[NSMutableDictionary alloc] init];
    return self;
}
- (id)serviceListener
{
    // TODO: Provide the distributed service listener when the IPC backend exists.
    return nil;
}
- (void)registerObject:(id)object withServicePath:(id)path
{
    if (object == nil || path == nil) return;
    @synchronized(self) { [_localObjects setObject:object forKey:path]; }
}
- (id)objectForServicePath:(id)path
{
    if (path == nil) return nil;
    @synchronized(self) { return [_localObjects objectForKey:path]; }
}
- (NSArray *)registeredServiceObjects
{
    @synchronized(self) { return [_localObjects.allValues copy]; }
}
- (id)objectForServicePath:(id)path app:(id)app doLaunch:(signed char)launch limitDate:(NSDate *)date
{
    return [self objectForServicePath:path app:app doLaunch:launch limitDate:date basePortName:nil];
}
- (id)objectForServicePath:(id)path app:(id)app doLaunch:(signed char)launch limitDate:(NSDate *)date basePortName:(id)name
{
    (void)app; (void)launch; (void)date; (void)name;
    return [self objectForServicePath:path];
}
- (void)unregisterObjectWithServicePath:(id)path
{
    if (path == nil) return;
    @synchronized(self) { [_localObjects removeObjectForKey:path]; }
}
@end
