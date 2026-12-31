// SPDX-License-Identifier: MIT
#import <AppKit/NSPasteboard.h>
#import <AppKit/NSPasteboardItem.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSPropertyListSerialization.h>
#import <Foundation/NSURL.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSObject (NSPasteboardDataProvider)
- (void)pasteboard:(id)pasteboard provideDataForType:(NSString *)type;
@end

@interface NSObject (NSPasteboardReadingTypes)
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard;
@end

@interface NSObject (NSPasteboardItemDataProvider)
- (void)pasteboard:(NSPasteboard *)pasteboard
              item:(NSPasteboardItem *)item
 provideDataForType:(NSString *)type;
@end

static NSMutableDictionary *NSPasteboardRegistry;
static NSString * const NSPasteboardGeneralName = @"NSGeneralPboard";
static char NSPasteboardTypeOwnersKey;
static char NSPasteboardTypeOrderKey;
static char NSPasteboardProviderRequestKey;
static char NSPasteboardItemValuesKey;
static char NSPasteboardItemProviderKey;
static char NSPasteboardItemRequestedTypesKey;

/*
 * Optional platform bridge.  The service class is deliberately discovered at
 * runtime so this framework remains usable on hosts without the service.
 * The bridge method accepts/returns property-list dictionaries only:
 * -pasteboard:performOperation:payload:.  Invalid/unavailable replies fall
 * through to the in-process implementation.
 * TODO: Confirm the platform's concrete service class and selector against
 * the target OS; this adapter avoids a dependency on private headers.
 */
static id NSPasteboardPlatformRequest(NSPasteboard *pasteboard,
                                      NSString *operation, NSDictionary *payload)
{
    Class serviceClass = objc_getClass("NSPasteboardPlatformService");
    if (serviceClass == Nil)
        serviceClass = objc_getClass("_NSPasteboardPlatformService");
    if (serviceClass == Nil)
        return nil;
    SEL selector = sel_registerName("pasteboard:performOperation:payload:");
    if (![serviceClass respondsToSelector:selector])
        return nil;
    NSDictionary *envelope = @{
        @"name": pasteboard.name ?: @"",
        @"operation": operation ?: @"",
        @"payload": payload ?: @{}
    };
    if (![NSPropertyListSerialization propertyList:envelope
                                  isValidForFormat:NSPropertyListBinaryFormat_v1_0])
        return nil;
    id reply = ((id (*)(id, SEL, id, id, id))objc_msgSend)(
        serviceClass, selector, pasteboard, operation, envelope);
    return [reply isKindOfClass:[NSDictionary class]] ? reply : nil;
}

static NSDictionary *NSPasteboardWireValue(id value)
{
    if ([value isKindOfClass:[NSData class]])
        return @{ @"kind": @"data", @"value": value };
    if ([value isKindOfClass:[NSString class]])
        return @{ @"kind": @"string", @"value": value };
    if (value != nil && [NSPropertyListSerialization propertyList:value
        isValidForFormat:NSPropertyListBinaryFormat_v1_0])
        return @{ @"kind": @"property-list", @"value": value };
    return nil;
}

static id NSPasteboardUnwireValue(id wire)
{
    if (![wire isKindOfClass:[NSDictionary class]])
        return nil;
    id kind = [wire objectForKey:@"kind"];
    id value = [wire objectForKey:@"value"];
    if (![kind isKindOfClass:[NSString class]])
        return nil;
    if (([kind isEqualToString:@"data"] && [value isKindOfClass:[NSData class]]) ||
        ([kind isEqualToString:@"string"] && [value isKindOfClass:[NSString class]]) ||
        ([kind isEqualToString:@"property-list"] &&
         [NSPropertyListSerialization propertyList:value
                                isValidForFormat:NSPropertyListBinaryFormat_v1_0]))
        return value;
    return nil;
}

static NSMutableDictionary *NSPasteboardTypeOwners(NSPasteboard *pasteboard)
{
    NSMutableDictionary *owners = objc_getAssociatedObject(
        pasteboard, &NSPasteboardTypeOwnersKey);
    if (owners == nil) {
        owners = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(pasteboard, &NSPasteboardTypeOwnersKey, owners,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return owners;
}

static id NSPasteboardRecordedTypeNames(id cachedTypeNames, NSString *type)
{
    NSMutableArray *declared = cachedTypeNames;
    if (declared == nil)
        declared = [[NSMutableArray alloc] init];
    if (![declared containsObject:type])
        [declared addObject:type];
    return declared;
}

static NSArray *NSPasteboardUniqueTypes(NSArray *types)
{
    NSMutableArray *unique = [[NSMutableArray alloc] init];
    for (id type in types)
        if ([type isKindOfClass:[NSString class]] && ![unique containsObject:type])
            [unique addObject:type];
    return unique;
}

static NSMutableArray *NSPasteboardTypeOrder(NSPasteboard *pasteboard)
{
    NSMutableArray *order = objc_getAssociatedObject(pasteboard,
                                                     &NSPasteboardTypeOrderKey);
    if (order == nil) {
        order = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(pasteboard, &NSPasteboardTypeOrderKey, order,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return order;
}

static void NSPasteboardAddOrderedType(NSPasteboard *pasteboard, NSString *type)
{
    NSMutableArray *order = NSPasteboardTypeOrder(pasteboard);
    if (![order containsObject:type])
        [order addObject:type];
}

@interface NSPasteboard ()
- (id)_valueForType:(NSString *)type;
@end

@implementation NSPasteboardItem
- (NSMutableDictionary *)_values
{
    NSMutableDictionary *values = objc_getAssociatedObject(self,
                                                            &NSPasteboardItemValuesKey);
    if (values == nil) {
        values = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(self, &NSPasteboardItemValuesKey, values,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return values;
}
- (NSArray *)types
{
    NSMutableArray *types = [NSMutableArray arrayWithArray:[self _values].allKeys];
    NSArray *promised = objc_getAssociatedObject(
        self, &NSPasteboardItemRequestedTypesKey);
    for (id type in promised ?: @[])
        if (![types containsObject:type])
            [types addObject:type];
    return [types copy];
}
- (id)dataForType:(NSString *)type
{
    id value = [[self _values] objectForKey:type];
    id provider = objc_getAssociatedObject(self, &NSPasteboardItemProviderKey);
    id requestedTypes = objc_getAssociatedObject(
        self, &NSPasteboardItemRequestedTypesKey);
    if (value == nil && provider != nil &&
        [requestedTypes isKindOfClass:[NSArray class]] &&
        [requestedTypes containsObject:type]) {
        NSMutableArray *requests = requestedTypes;
        @synchronized (requests) {
            if ([requests containsObject:type]) {
                [requests removeObject:type];
                if ([provider respondsToSelector:
                        @selector(pasteboard:item:provideDataForType:)])
                    [provider pasteboard:nil item:self provideDataForType:type];
            }
        }
        value = [[self _values] objectForKey:type];
    }
    if ([value isKindOfClass:[NSData class]])
        return value;
    if ([value isKindOfClass:[NSString class]])
        return [value dataUsingEncoding:4];
    if ([NSPropertyListSerialization propertyList:value
                               isValidForFormat:NSPropertyListBinaryFormat_v1_0])
        return [NSPropertyListSerialization dataWithPropertyList:value
            format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
    return nil;
}
- (BOOL)setDataProvider:(id)provider forTypes:(NSArray *)types
{
    if (provider == nil || ![types isKindOfClass:[NSArray class]])
        return NO;
    NSArray *validTypes = NSPasteboardUniqueTypes(types);
    if (validTypes.count == 0)
        return NO;
    objc_setAssociatedObject(self, &NSPasteboardItemProviderKey, provider,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSPasteboardItemRequestedTypesKey,
                             [validTypes mutableCopy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return YES;
}
- (BOOL)setData:(NSData *)data forType:(NSString *)type
{
    if (![data isKindOfClass:[NSData class]] ||
        ![type isKindOfClass:[NSString class]])
        return NO;
    [[self _values] setObject:[data copy] forKey:type];
    return YES;
}
- (BOOL)setString:(NSString *)string forType:(NSString *)type
{
    return [string isKindOfClass:[NSString class]] &&
        [self setData:[string dataUsingEncoding:4] forType:type];
}
- (BOOL)setPropertyList:(id)value forType:(NSString *)type
{
    if (![type isKindOfClass:[NSString class]] ||
        ![NSPropertyListSerialization propertyList:value
                                  isValidForFormat:NSPropertyListBinaryFormat_v1_0])
        return NO;
    [[self _values] setObject:value forKey:type];
    return YES;
}
- (NSString *)stringForType:(NSString *)type
{
    id value = [self dataForType:type];
    if ([value isKindOfClass:[NSString class]])
        return value;
    if ([value isKindOfClass:[NSData class]])
        return [[NSString alloc] initWithData:value encoding:4];
    return nil;
}
- (id)propertyListForType:(NSString *)type
{
    id value = [self dataForType:type];
    if ([value isKindOfClass:[NSData class]]) {
        NSPropertyListFormat format = NSPropertyListBinaryFormat_v1_0;
        NSError *error = nil;
        return [NSPropertyListSerialization propertyListWithData:value
            options:NSPropertyListImmutable format:&format error:&error];
    }
    return value;
}
@end

@implementation NSPasteboard

- (id)_valueForType:(NSString *)type
{
    id value = nil;
    id owner = nil;
    @synchronized (self) {
        value = [(NSDictionary *)_pboard objectForKey:type];
        if (value == nil && [_cachedTypeNames containsObject:type])
            owner = [NSPasteboardTypeOwners(self) objectForKey:type];
    }
    if (value == nil) {
        NSDictionary *reply = NSPasteboardPlatformRequest(self, @"read",
            @{ @"type": type ?: @"" });
        value = NSPasteboardUnwireValue([reply objectForKey:@"value"]);
        if (value != nil)
            return value;
    }
    if (value == nil && owner != nil) {
        NSMutableArray *requests = objc_getAssociatedObject(
            self, &NSPasteboardProviderRequestKey);
        if (requests == nil) {
            requests = [[NSMutableArray alloc] init];
            objc_setAssociatedObject(self, &NSPasteboardProviderRequestKey, requests,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        @synchronized (requests) {
            if ([requests containsObject:type])
                return nil;
            [requests addObject:type];
        }
        if ([owner respondsToSelector:@selector(pasteboard:provideDataForType:)])
            [owner pasteboard:self provideDataForType:type];
        @synchronized (requests) {
            [requests removeObject:type];
        }
        @synchronized (self) {
            value = [(NSDictionary *)_pboard objectForKey:type];
            if (value != nil)
                [NSPasteboardTypeOwners(self) removeObjectForKey:type];
        }
    }
    return value;
}

+ (void)initialize
{
    if (self == [NSPasteboard class])
        NSPasteboardRegistry = [[NSMutableDictionary alloc] init];
}

+ (instancetype)generalPasteboard
{
    return [self pasteboardWithName:NSPasteboardGeneralName];
}

+ (instancetype)pasteboardWithName:(NSString *)name
{
    if (name == nil)
        return nil;
    @synchronized (self) {
        NSPasteboard *pasteboard = [NSPasteboardRegistry objectForKey:name];
        if (pasteboard == nil) {
            pasteboard = [[self alloc] init];
            if (pasteboard == nil)
                return nil;
            pasteboard->_pboard = [[NSMutableDictionary alloc] init];
            pasteboard->_cachedTypeNameChangeCount = -1;
            pasteboard->_owners = [name copy];
            [NSPasteboardRegistry setObject:pasteboard forKey:name];
        }
        return pasteboard;
    }
}

- (NSString *)name { return _owners; }
- (long long)changeCount { return _gen; }

- (NSArray *)types
{
    @synchronized (self) {
        return [_cachedTypeNames copy] ?: @[];
    }
}

- (long long)clearContents
{
    (void)NSPasteboardPlatformRequest(self, @"clear", @{});
    @synchronized (self) {
        [(NSMutableDictionary *)_pboard removeAllObjects];
        _pasteboardItems = nil;
        _cachedTypeNames = nil;
        [NSPasteboardTypeOrder(self) removeAllObjects];
        [NSPasteboardTypeOwners(self) removeAllObjects];
        [objc_getAssociatedObject(self, &NSPasteboardProviderRequestKey)
            removeAllObjects];
        _gen++;
        _cachedTypeNameChangeCount = -1;
        return _gen;
    }
}

- (long long)declareTypes:(NSArray *)types owner:(id)owner
{
    NSArray *safeTypes = NSPasteboardUniqueTypes(types);
    (void)NSPasteboardPlatformRequest(self, @"declare",
        @{ @"types": safeTypes, @"owner-backed": @(owner != nil) });
    @synchronized (self) {
        [(NSMutableDictionary *)_pboard removeAllObjects];
        _pasteboardItems = nil;
        _cachedTypeNames = NSPasteboardUniqueTypes(types);
        NSMutableArray *order = NSPasteboardTypeOrder(self);
        [order removeAllObjects];
        [order addObjectsFromArray:_cachedTypeNames];
        NSMutableDictionary *owners = NSPasteboardTypeOwners(self);
        [owners removeAllObjects];
        if (owner != nil)
            for (NSString *type in _cachedTypeNames)
                [owners setObject:owner forKey:type];
        _gen++;
        _cachedTypeNameChangeCount = -1;
        return _gen;
    }
}

- (long long)addTypes:(NSArray *)types owner:(id)owner
{
    @synchronized (self) {
        NSMutableArray *declared = _cachedTypeNames;
        if (declared == nil)
            declared = [[NSMutableArray alloc] init];
        BOOL changed = NO;
        for (NSString *type in NSPasteboardUniqueTypes(types)) {
            if (![declared containsObject:type]) {
                [declared addObject:type];
                NSPasteboardAddOrderedType(self, type);
                if (owner != nil)
                    [NSPasteboardTypeOwners(self) setObject:owner forKey:type];
                changed = YES;
            }
        }
        if (changed) {
            _cachedTypeNames = declared;
            _gen++;
            _cachedTypeNameChangeCount = -1;
        }
        return _gen;
    }
}

- (void)releaseGlobally
{
    @synchronized ([NSPasteboard class]) {
        if ([NSPasteboardRegistry objectForKey:_owners] == self) {
            [self clearContents];
            [NSPasteboardRegistry removeObjectForKey:_owners];
        }
    }
}

- (BOOL)setData:(NSData *)data forType:(NSString *)type
{
    if (data == nil || type == nil)
        return NO;
    NSDictionary *wire = NSPasteboardWireValue(data);
    if (wire != nil)
        (void)NSPasteboardPlatformRequest(self, @"write",
            @{ @"type": type, @"value": wire });
    @synchronized (self) {
        BOOL isNewType = ![_cachedTypeNames containsObject:type];
        [(NSMutableDictionary *)_pboard setObject:[data copy] forKey:type];
        _cachedTypeNames = NSPasteboardRecordedTypeNames(_cachedTypeNames, type);
        NSPasteboardAddOrderedType(self, type);
        [NSPasteboardTypeOwners(self) removeObjectForKey:type];
        if (isNewType)
            _gen++;
        _cachedTypeNameChangeCount = -1;
    }
    return YES;
}

- (BOOL)setString:(NSString *)string forType:(NSString *)type
{
    if (string == nil || type == nil)
        return NO;
    NSDictionary *wire = NSPasteboardWireValue(string);
    if (wire != nil)
        (void)NSPasteboardPlatformRequest(self, @"write",
            @{ @"type": type, @"value": wire });
    if ([type isEqualToString:@"public.file-url"]) {
        NSURL *url = [NSURL URLWithString:string];
        if (url != nil)
            return [self setPropertyList:[url absoluteString] forType:type];
    }
    @synchronized (self) {
        BOOL isNewType = ![_cachedTypeNames containsObject:type];
        [(NSMutableDictionary *)_pboard setObject:[string copy] forKey:type];
        _cachedTypeNames = NSPasteboardRecordedTypeNames(_cachedTypeNames, type);
        NSPasteboardAddOrderedType(self, type);
        [NSPasteboardTypeOwners(self) removeObjectForKey:type];
        if (isNewType)
            _gen++;
        _cachedTypeNameChangeCount = -1;
    }
    return YES;
}

- (BOOL)setPropertyList:(id)propertyList forType:(NSString *)type
{
    if (propertyList == nil || type == nil ||
        ![NSPropertyListSerialization propertyList:propertyList
                                isValidForFormat:NSPropertyListBinaryFormat_v1_0])
        return NO;
    NSDictionary *wire = NSPasteboardWireValue(propertyList);
    if (wire != nil)
        (void)NSPasteboardPlatformRequest(self, @"write",
            @{ @"type": type, @"value": wire });
    @synchronized (self) {
        BOOL isNewType = ![_cachedTypeNames containsObject:type];
        [(NSMutableDictionary *)_pboard setObject:propertyList forKey:type];
        _cachedTypeNames = NSPasteboardRecordedTypeNames(_cachedTypeNames, type);
        NSPasteboardAddOrderedType(self, type);
        [NSPasteboardTypeOwners(self) removeObjectForKey:type];
        if (isNewType)
            _gen++;
        _cachedTypeNameChangeCount = -1;
    }
    return YES;
}

- (id)dataForType:(NSString *)type
{
    if (type == nil)
        return nil;
    id value = [self _valueForType:type];
    if ([value isKindOfClass:[NSData class]])
        return value;
    if ([value isKindOfClass:[NSString class]])
        return [(NSString *)value dataUsingEncoding:4];
    if ([NSPropertyListSerialization propertyList:value
                               isValidForFormat:NSPropertyListBinaryFormat_v1_0]) {
        NSError *error = nil;
        NSData *data = [NSPropertyListSerialization dataWithPropertyList:value
                                                                  format:NSPropertyListBinaryFormat_v1_0
                                                                 options:0
                                                                   error:&error];
        return error == nil ? data : nil;
    }
    return nil;
}

- (NSString *)stringForType:(NSString *)type
{
    if (type == nil)
        return nil;
    id value = [self _valueForType:type];
    if ([value isKindOfClass:[NSString class]])
        return value;
    if ([value isKindOfClass:[NSData class]])
        return [[NSString alloc] initWithData:value encoding:4];
    if ([value isKindOfClass:[NSURL class]])
        return [value absoluteString];
    if ([type isEqualToString:@"public.file-url"] &&
        [value isKindOfClass:[NSDictionary class]]) {
        id urlString = [value objectForKey:@"url"];
        return [urlString isKindOfClass:[NSString class]] ? urlString : nil;
    }
    return nil;
}

- (id)propertyListForType:(NSString *)type
{
    if (type == nil)
        return nil;
    id value = [self _valueForType:type];
    if ([value isKindOfClass:[NSData class]]) {
        NSPropertyListFormat format = NSPropertyListOpenStepFormat;
        return [NSPropertyListSerialization propertyListWithData:value
                                                         options:NSPropertyListImmutable
                                                          format:&format error:NULL];
    }
    return value;
}

- (NSString *)availableTypeFromArray:(NSArray *)types
{
    if (![types isKindOfClass:[NSArray class]])
        return nil;
    @synchronized (self) {
        for (id type in types)
            if ([type isKindOfClass:[NSString class]] &&
                [_cachedTypeNames containsObject:type])
                return type;
    }
    return nil;
}

- (BOOL)canReadObjectForClasses:(NSArray *)classes options:(NSDictionary *)options
{
    (void)options;
    if (![classes isKindOfClass:[NSArray class]])
        return NO;

    NSArray *availableTypes = self.types;
    for (id candidate in classes) {
        if (!object_isClass(candidate) ||
            ![candidate respondsToSelector:
                @selector(readableTypesForPasteboard:)])
            continue;

        NSArray *readableTypes = [candidate readableTypesForPasteboard:self];
        if (![readableTypes isKindOfClass:[NSArray class]])
            continue;
        for (id type in readableTypes) {
            if ([type isKindOfClass:[NSString class]] &&
                [availableTypes containsObject:type])
                return YES;
        }
    }
    return NO;
}

- (NSArray *)readObjectsForClasses:(NSArray *)classes options:(NSDictionary *)options
{
    if (![self canReadObjectForClasses:classes options:options])
        return @[];
    NSMutableArray *objects = [[NSMutableArray alloc] init];
    for (id candidate in classes) {
        if (!object_isClass(candidate) ||
            ![candidate respondsToSelector:@selector(readableTypesForPasteboard:)])
            continue;
        NSArray *readable = [candidate readableTypesForPasteboard:self];
        if (![readable isKindOfClass:[NSArray class]])
            continue;
        for (NSString *type in readable) {
            if (![type isKindOfClass:[NSString class]] ||
                ![self.types containsObject:type])
                continue;
            id object = nil;
            SEL initializer = sel_registerName("initWithPasteboardPropertyList:ofType:");
            if ([candidate instancesRespondToSelector:initializer]) {
                id value = [self propertyListForType:type];
                if (value == nil)
                    value = [self dataForType:type];
                object = ((id (*)(id, SEL, id, id))objc_msgSend)(
                    [candidate alloc], initializer, value, type);
            } else if ([candidate instancesRespondToSelector:
                            @selector(readFromPasteboard:)]) {
                object = ((id (*)(id, SEL, id))objc_msgSend)(
                    [candidate alloc], @selector(readFromPasteboard:), self);
            }
            if (object != nil) {
                [objects addObject:object];
                break;
            }
        }
    }
    return objects;
}

- (BOOL)writeObjects:(NSArray *)objects
{
    if (![objects isKindOfClass:[NSArray class]])
        return NO;
    NSMutableArray *items = [[NSMutableArray alloc] init];
    for (id object in objects) {
        NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
        BOOL wrote = NO;
        if ([object isKindOfClass:[NSPasteboardItem class]]) {
            [items addObject:object];
            continue;
        }
        if ([object respondsToSelector:@selector(writableTypesForPasteboard:)]) {
            NSArray *types = ((id (*)(id, SEL, id))objc_msgSend)(
                object, sel_registerName("writableTypesForPasteboard:"), self);
            if ([types isKindOfClass:[NSArray class]]) {
                for (id type in types) {
                    if (![type isKindOfClass:[NSString class]])
                        continue;
                    id value = nil;
                    if ([object respondsToSelector:
                            @selector(pasteboardPropertyListForType:)])
                        value = ((id (*)(id, SEL, id))objc_msgSend)(
                            object, @selector(pasteboardPropertyListForType:), type);
                    if ([value isKindOfClass:[NSString class]])
                        wrote |= [item setString:value forType:type];
                    else if ([value isKindOfClass:[NSData class]])
                        wrote |= [item setData:value forType:type];
                    else if (value != nil)
                        wrote |= [item setPropertyList:value forType:type];
                }
            }
        }
        if (!wrote)
            return NO;
        [items addObject:item];
    }
    if (items.count == 0)
        return NO;
    NSMutableArray *allTypes = [[NSMutableArray alloc] init];
    for (NSPasteboardItem *item in items)
        for (NSString *type in item.types)
            if (![allTypes containsObject:type])
                [allTypes addObject:type];
    [self declareTypes:allTypes owner:nil];
    @synchronized (self) {
        _pasteboardItems = [items copy];
        for (NSPasteboardItem *item in items)
            for (NSString *type in item.types) {
                id value = [item dataForType:type];
                if (value != nil && [(NSDictionary *)_pboard objectForKey:type] == nil)
                    [(NSMutableDictionary *)_pboard setObject:value forKey:type];
            }
    }
    return YES;
}

- (NSArray<NSPasteboardItem *> *)pasteboardItems
{
    @synchronized (self) {
        return [_pasteboardItems copy] ?: @[];
    }
}

@end
