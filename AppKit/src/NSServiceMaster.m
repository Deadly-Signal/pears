// SPDX-License-Identifier: MIT
#import <AppKit/NSServiceMaster.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSString.h>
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
    (void)identifier; (void)name;
    // TODO: Query the system service registry when its IPC endpoint is available.
    return nil;
}
+ (id)copyServiceForUUID:(id)uuid { (void)uuid; return nil; }
+ (id)internalRunService:(id)service pboard:(id)pboard flags:(unsigned long long)flags cancelledHint:(const char *)hint
{
    return [self internalRunService:service pboard:pboard requestingApp:nil flags:flags cancelledHint:hint];
}
+ (id)internalRunService:(id)service pboard:(id)pboard requestingApp:(id)app flags:(unsigned long long)flags cancelledHint:(const char *)hint
{
    (void)service; (void)pboard; (void)app; (void)flags; (void)hint;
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
    // TODO: Provide the distributed service listener when IPC is available.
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
