// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>

static const NSUInteger NSIBObjectDataMaximumDecodedEntries = 65536;

static id NSIBObjectDataDecodeMap(NSCoder *coder, NSString *key, id fallback)
{
    id value = [coder decodeObjectForKey:key];
    if (![value isKindOfClass:[NSMapTable class]])
        return fallback;
    if ([(NSMapTable *)value count] > NSIBObjectDataMaximumDecodedEntries)
        return fallback;
    return value;
}

@implementation NSIBObjectData
- (instancetype)init
{
    self = [super init];
    if (self) { objectTable = [NSMapTable strongToStrongObjectsMapTable]; nameTable = [NSMapTable strongToStrongObjectsMapTable];
        visibleWindows = [NSMutableSet set]; connections = [NSMutableArray array]; oidTable = [NSMapTable strongToStrongObjectsMapTable];
        classTable = [NSMapTable strongToStrongObjectsMapTable]; instantiatedObjectTable = [NSMapTable strongToStrongObjectsMapTable]; }
    return self;
}
- (id)rootObject { return rootObject; }
- (void)setRootObject:(id)value { rootObject = value; }
- (id)connections { return connections; }
- (void)setConnections:(id)value { connections = value; }
- (id)firstResponder { return firstResponder; }
- (void)setFirstResponder:(id)value { firstResponder = value; }
- (id)targetFramework { return targetFramework; }
- (void)setTargetFramework:(id)value { if (targetFramework != value) targetFramework = [value copy]; }
- (id)visibleWindows { return visibleWindows; }
- (void)setVisibleWindows:(id)value { visibleWindows = value; }
- (unsigned long long)nextObjectID { return nextOid; }
- (void)setNextObjectID:(unsigned long long)value { nextOid = value; }
- (void)nibInstantiateWithOwner:(id)owner topLevelObjects:(id)objects
{
    (void)owner;
    for (id connection in connections)
        if ([connection respondsToSelector:@selector(establishConnection)]) [connection establishConnection];
    (void)objects;
}
- (void)encodeWithCoder:(id)coder
{
    // TODO: Match Tahoe's private map-table wire schema; encoding NSMapTable
    // directly preserves local behavior but is not a verified archive format.
    [coder encodeObject:rootObject forKey:@"NSRoot"];
    [coder encodeObject:connections forKey:@"NSConnections"];
    [coder encodeObject:firstResponder forKey:@"NSFirstResponder"];
    [coder encodeObject:targetFramework forKey:@"NSTargetFramework"];
    [coder encodeObject:visibleWindows forKey:@"NSVisibleWindows"];
    [coder encodeObject:objectTable forKey:@"NSObjectTable"];
    [coder encodeObject:nameTable forKey:@"NSNameTable"];
    [coder encodeObject:oidTable forKey:@"NSOIDTable"];
    [coder encodeObject:classTable forKey:@"NSClassTable"];
    [coder encodeInt64:(int64_t)nextOid forKey:@"NSNextObjectID"];
}
- (instancetype)initWithCoder:(id)coder
{
    // TODO: Restore version-0 identifiers only after the legacy archive key
    // mapping is measured; absent keys currently retain initialized defaults.
    self = [self init];
    if (self) {
        rootObject = [coder decodeObjectForKey:@"NSRoot"];
        id decodedConnections = [coder decodeObjectForKey:@"NSConnections"];
        if ([decodedConnections isKindOfClass:[NSArray class]] &&
            [decodedConnections count] <= NSIBObjectDataMaximumDecodedEntries)
            connections = [decodedConnections mutableCopy];
        firstResponder = [coder decodeObjectForKey:@"NSFirstResponder"];
        id decodedFramework = [coder decodeObjectForKey:@"NSTargetFramework"];
        if ([decodedFramework isKindOfClass:[NSString class]])
            targetFramework = [decodedFramework copy];
        id decodedWindows = [coder decodeObjectForKey:@"NSVisibleWindows"];
        if ([decodedWindows isKindOfClass:[NSSet class]] &&
            [decodedWindows count] <= NSIBObjectDataMaximumDecodedEntries)
            visibleWindows = [decodedWindows mutableCopy];
        objectTable = NSIBObjectDataDecodeMap(coder, @"NSObjectTable", objectTable);
        nameTable = NSIBObjectDataDecodeMap(coder, @"NSNameTable", nameTable);
        oidTable = NSIBObjectDataDecodeMap(coder, @"NSOIDTable", oidTable);
        classTable = NSIBObjectDataDecodeMap(coder, @"NSClassTable", classTable);
        int64_t decodedNextOid = [coder decodeInt64ForKey:@"NSNextObjectID"];
        if (decodedNextOid >= 0)
            nextOid = (unsigned long long)decodedNextOid;
    }
    return self;
}
@end
