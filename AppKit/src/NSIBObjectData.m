// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <AppKit/NSClassSwapper.h>
#import <AppKit/NSCustomObject.h>
#import <AppKit/NSCustomView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static const NSUInteger NSIBObjectDataMaximumDecodedEntries = 65536;

static NSMapTable *NSIBObjectDataNewMap(void)
{
    return [NSMapTable strongToStrongObjectsMapTable];
}

static NSMapTable *NSIBObjectDataDecodeMap(NSCoder *coder, NSString *key,
                                           NSMapTable *fallback)
{
    id value = [coder decodeObjectForKey:key];
    if ([value isKindOfClass:[NSMapTable class]] &&
        [value count] <= NSIBObjectDataMaximumDecodedEntries)
        return value;
    NSArray *entries = [coder decodeObjectForKey:[key stringByAppendingString:@"Entries"]];
    if (![entries isKindOfClass:[NSArray class]] ||
        [entries count] > NSIBObjectDataMaximumDecodedEntries)
        return fallback;
    NSMapTable *result = NSIBObjectDataNewMap();
    for (id pair in entries) {
        if (![pair isKindOfClass:[NSArray class]] || [pair count] != 2 ||
            [pair objectAtIndex:0] == nil || [pair objectAtIndex:1] == nil)
            continue;
        [result setObject:[pair objectAtIndex:1] forKey:[pair objectAtIndex:0]];
    }
    return result;
}

static NSArray *NSIBObjectDataPairs(NSMapTable *table)
{
    if (table == nil || [table count] > NSIBObjectDataMaximumDecodedEntries)
        return @[];
    NSMutableArray *pairs = [NSMutableArray arrayWithCapacity:[table count]];
    NSEnumerator *keys = [table keyEnumerator];
    id key = nil;
    while ((key = [keys nextObject]) != nil) {
        id value = [table objectForKey:key];
        if (value != nil)
            [pairs addObject:@[key, value]];
    }
    return pairs;
}

@implementation NSIBObjectData
- (instancetype)init
{
    self = [super init];
    if (self) {
        objectTable = NSIBObjectDataNewMap();
        nameTable = NSIBObjectDataNewMap();
        oidTable = NSIBObjectDataNewMap();
        classTable = NSIBObjectDataNewMap();
        instantiatedObjectTable = NSIBObjectDataNewMap();
        visibleWindows = [NSMutableSet set];
        connections = [NSMutableArray array];
    }
    return self;
}
- (id)objectTable { return objectTable; }
- (id)nameTable { return nameTable; }
- (id)oidTable { return oidTable; }
- (id)classTable { return classTable; }
- (id)rootObject { return rootObject; }
- (void)setRootObject:(id)value { rootObject = value; }
- (id)connections { return connections; }
- (void)setConnections:(id)value
{
    connections = [value isKindOfClass:[NSArray class]] ? [value mutableCopy] :
        [NSMutableArray array];
}
- (id)firstResponder { return firstResponder; }
- (void)setFirstResponder:(id)value { firstResponder = value; }
- (id)targetFramework { return targetFramework; }
- (void)setTargetFramework:(id)value
{
    if (targetFramework != value)
        targetFramework = [value isKindOfClass:[NSString class]] ? [value copy] : nil;
}
- (id)visibleWindows { return visibleWindows; }
- (void)setVisibleWindows:(id)value
{
    visibleWindows = [value isKindOfClass:[NSSet class]] ? [value mutableCopy] :
        [NSMutableSet set];
}
- (unsigned long long)nextObjectID { return nextOid; }
- (void)setNextObjectID:(unsigned long long)value { nextOid = value; }
- (signed char)shouldEncodeDesigntimeData
{
    return [objc_getAssociatedObject(self, @selector(shouldEncodeDesigntimeData)) boolValue];
}
- (void)setShouldEncodeDesigntimeData:(signed char)value
{
    objc_setAssociatedObject(self, @selector(shouldEncodeDesigntimeData), @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (id)instantiateObject:(id)object
{
    if (object == nil)
        return nil;
    id existing = [instantiatedObjectTable objectForKey:object];
    if (existing != nil)
        return existing;
    id result = object;
    if ([object respondsToSelector:@selector(nibInstantiate)])
        result = [object nibInstantiate];
    else if ([object respondsToSelector:@selector(nibInstantiateWithObjectInstantiator:)])
        result = [object nibInstantiateWithObjectInstantiator:self];
    if (result != nil)
        [instantiatedObjectTable setObject:result forKey:object];
    return result;
}
- (void)_assignObjectIds
{
    if (nextOid == 0)
        nextOid = 1;
    NSEnumerator *objects = [objectTable objectEnumerator];
    id object = nil;
    while ((object = [objects nextObject]) != nil) {
        if ([oidTable objectForKey:object] == nil) {
            [oidTable setObject:@(nextOid) forKey:object];
            nextOid++;
        }
    }
}
- (void)_encodeMapTable:(id)table forTypes:(const char *)types withCoder:(id)coder
{
    (void)types;
    [coder encodeObject:NSIBObjectDataPairs(table) forKey:@"NSMapTableEntries"];
}
- (void)_encodeObjectValuedMapTable:(id)table withCoder:(id)coder
{
    [self _encodeMapTable:table forTypes:"@@:" withCoder:coder];
}
- (void)_encodeIntValuedMapTable:(id)table withCoder:(id)coder
{
    [self _encodeMapTable:table forTypes:"@Q" withCoder:coder];
}
- (void)_readVersion0:(id)version0
{
    if (![version0 isKindOfClass:[NSDictionary class]])
        return;
    NSDictionary *archive = version0;
    id value = archive[@"NSRoot"] ?: archive[@"rootObject"];
    if (value != nil) rootObject = value;
    value = archive[@"NSConnections"] ?: archive[@"connections"];
    if ([value isKindOfClass:[NSArray class]] &&
        [value count] <= NSIBObjectDataMaximumDecodedEntries)
        connections = [value mutableCopy];
    value = archive[@"NSObjectTable"] ?: archive[@"objectTable"];
    if ([value isKindOfClass:[NSMapTable class]]) objectTable = value;
    value = archive[@"NSNameTable"] ?: archive[@"nameTable"];
    if ([value isKindOfClass:[NSMapTable class]]) nameTable = value;
}
- (void)_addEarlyDecodingObjectsFromObjectList:(id)list toConnections:(id)target
{
    if (![list isKindOfClass:[NSArray class]] || ![target respondsToSelector:@selector(addObject:)])
        return;
    for (id object in list) {
        if ([object respondsToSelector:@selector(establishConnection)])
            [target addObject:object];
    }
}
- (void)_removeEarlyDecodingObjectConnectionsFromConnections:(id)target
{
    if (![target respondsToSelector:@selector(removeObject:)])
        return;
    for (id connection in [connections copy])
        if ([connection respondsToSelector:@selector(establishConnection)])
            [target removeObject:connection];
}
- (void)nibInstantiateWithOwner:(id)owner topLevelObjects:(id)objects
{
    [self nibInstantiateWithOwner:owner options:nil topLevelObjects:objects];
}
- (void)nibInstantiateWithOwner:(id)owner options:(id)options topLevelObjects:(id)objects
{
    if (owner != nil && [nameTable respondsToSelector:@selector(setObject:forKey:)])
        [nameTable setObject:owner forKey:@"NSOwner"];
    [self _assignObjectIds];
    NSEnumerator *values = [objectTable objectEnumerator];
    id value = nil;
    NSMutableArray *top = [NSMutableArray array];
    while ((value = [values nextObject]) != nil) {
        id instance = [self instantiateObject:value];
        if (instance != nil && instance != owner && instance != firstResponder &&
            [instance respondsToSelector:@selector(window)])
            [top addObject:instance];
    }
    for (id connection in connections)
        if ([connection respondsToSelector:@selector(instantiateWithObjectInstantiator:)])
            [connection instantiateWithObjectInstantiator:self];
    for (id connection in connections)
        if ([connection respondsToSelector:@selector(establishConnection)])
            [connection establishConnection];
    if ([objects respondsToSelector:@selector(addObjectsFromArray:)])
        [objects addObjectsFromArray:top];
    if ([options isKindOfClass:[NSDictionary class]]) {
        id requestedTop = options[@"NSNibTopLevelObjects"];
        if ([requestedTop respondsToSelector:@selector(addObjectsFromArray:)])
            [requestedTop addObjectsFromArray:top];
    }
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeInteger:1 forKey:@"NSVersion"];
    [coder encodeObject:rootObject forKey:@"NSRoot"];
    [coder encodeObject:connections forKey:@"NSConnections"];
    [coder encodeObject:firstResponder forKey:@"NSFirstResponder"];
    [coder encodeObject:targetFramework forKey:@"NSTargetFramework"];
    [coder encodeObject:visibleWindows forKey:@"NSVisibleWindows"];
    [coder encodeObject:NSIBObjectDataPairs(objectTable) forKey:@"NSObjectTableEntries"];
    [coder encodeObject:NSIBObjectDataPairs(nameTable) forKey:@"NSNameTableEntries"];
    [coder encodeObject:NSIBObjectDataPairs(oidTable) forKey:@"NSOIDTableEntries"];
    [coder encodeObject:NSIBObjectDataPairs(classTable) forKey:@"NSClassTableEntries"];
    [coder encodeObject:NSIBObjectDataPairs(instantiatedObjectTable)
                  forKey:@"NSInstantiatedObjectTableEntries"];
    [coder encodeInt64:(int64_t)MIN(nextOid, INT64_MAX) forKey:@"NSNextObjectID"];
    [coder encodeBool:[self shouldEncodeDesigntimeData] forKey:@"NSShouldEncodeDesigntimeData"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self == nil)
        return nil;
    id root = [coder decodeObjectForKey:@"NSRoot"];
    if (root == nil && [coder containsValueForKey:@"NSVersion"])
        [self _readVersion0:[coder decodeObjectForKey:@"NSVersion0"]];
    else
        rootObject = root;
    id decoded = [coder decodeObjectForKey:@"NSConnections"];
    if ([decoded isKindOfClass:[NSArray class]] &&
        [decoded count] <= NSIBObjectDataMaximumDecodedEntries)
        connections = [decoded mutableCopy];
    firstResponder = [coder decodeObjectForKey:@"NSFirstResponder"];
    decoded = [coder decodeObjectForKey:@"NSTargetFramework"];
    if ([decoded isKindOfClass:[NSString class]]) targetFramework = [decoded copy];
    decoded = [coder decodeObjectForKey:@"NSVisibleWindows"];
    if ([decoded isKindOfClass:[NSSet class]] &&
        [decoded count] <= NSIBObjectDataMaximumDecodedEntries)
        visibleWindows = [decoded mutableCopy];
    objectTable = NSIBObjectDataDecodeMap(coder, @"NSObjectTable", objectTable);
    nameTable = NSIBObjectDataDecodeMap(coder, @"NSNameTable", nameTable);
    oidTable = NSIBObjectDataDecodeMap(coder, @"NSOIDTable", oidTable);
    classTable = NSIBObjectDataDecodeMap(coder, @"NSClassTable", classTable);
    instantiatedObjectTable = NSIBObjectDataDecodeMap(coder,
        @"NSInstantiatedObjectTable", instantiatedObjectTable);
    int64_t counter = [coder decodeInt64ForKey:@"NSNextObjectID"];
    if (counter >= 0 && (uint64_t)counter <= UINT32_MAX)
        nextOid = (unsigned long long)counter;
    [self setShouldEncodeDesigntimeData:
        [coder decodeBoolForKey:@"NSShouldEncodeDesigntimeData"]];
    return self;
}
@end
