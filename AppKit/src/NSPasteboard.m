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
#import <Foundation/NSPathUtilities.h>
#import <Foundation/NSFileManager.h>
#import "NSPasteboardService.h"
#import <objc/message.h>
#import <objc/runtime.h>
#import <sys/types.h>
#import <sys/stat.h>
#import <sys/file.h>
#import <fcntl.h>
#import <unistd.h>
#import <errno.h>
#import <stdlib.h>
#import <string.h>
#import <stdio.h>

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
static char NSPasteboardItemTypeOrderKey;
static char NSPasteboardReplaceContentsKey;
static char NSPasteboardLocalOnlyKey;

// The disk record is a property list so values are bounded and validated by
// Foundation.  The lock file serializes independent processes' transactions.
static const char *NSPasteboardTemporaryDirectory(void)
{
    NSString *base = NSTemporaryDirectory();
    return [base isKindOfClass:[NSString class]] && base.length != 0
        ? base.fileSystemRepresentation : NULL;
}

static BOOL NSPasteboardValidName(NSString *name)
{
    if (![name isKindOfClass:[NSString class]] || name.length == 0 ||
        name.length > 200 || [name isEqualToString:@"."] ||
        [name isEqualToString:@".."])
        return NO;
    for (NSUInteger index = 0; index < name.length; index++) {
        unichar character = [name characterAtIndex:index];
        if (!((character >= 'a' && character <= 'z') ||
              (character >= 'A' && character <= 'Z') ||
              (character >= '0' && character <= '9') ||
              character == '-' || character == '_' || character == '.'))
            return NO;
    }
    return YES;
}

typedef struct {
    NSData *payload;
    uint32_t typeCount;
    uint64_t proposedGeneration;
    BOOL replaceContents;
    NSData *committedPayload;
} NSPasteboardServiceWrite;

static int NSPasteboardServiceReplace(void *opaque,
    const unsigned char *current, size_t currentSize, uint64_t generation,
    unsigned char **replacement, size_t *replacementSize,
    uint32_t *replacementTypeCount, uint64_t *replacementGeneration)
{
    NSPasteboardServiceWrite *write = opaque;
    if (write->payload.length > PB_SERVICE_MAX_BYTES ||
        write->typeCount > PB_SERVICE_MAX_TYPES)
        return EFBIG;
    NSData *finalPayload = write->payload;
    uint32_t finalTypeCount = write->typeCount;
    if (!write->replaceContents && currentSize != 0) {
        NSData *currentData = [NSData dataWithBytes:current length:currentSize];
        NSPropertyListFormat currentFormat = NSPropertyListBinaryFormat_v1_0;
        NSPropertyListFormat desiredFormat = NSPropertyListBinaryFormat_v1_0;
        NSDictionary *currentObject = [NSPropertyListSerialization
            propertyListWithData:currentData options:NSPropertyListImmutable
            format:&currentFormat error:NULL];
        NSDictionary *desiredObject = [NSPropertyListSerialization
            propertyListWithData:write->payload options:NSPropertyListImmutable
            format:&desiredFormat error:NULL];
        if ([currentObject isKindOfClass:[NSDictionary class]] &&
            [desiredObject isKindOfClass:[NSDictionary class]] &&
            [[currentObject objectForKey:@"types"] isKindOfClass:[NSArray class]] &&
            [[desiredObject objectForKey:@"types"] isKindOfClass:[NSArray class]] &&
            [[currentObject objectForKey:@"values"] isKindOfClass:[NSDictionary class]] &&
            [[desiredObject objectForKey:@"values"] isKindOfClass:[NSDictionary class]]) {
            NSArray *currentTypes = [currentObject objectForKey:@"types"];
            NSArray *desiredTypes = [desiredObject objectForKey:@"types"];
            NSDictionary *currentValues = [currentObject objectForKey:@"values"];
            NSDictionary *desiredValues = [desiredObject objectForKey:@"values"];
            NSMutableArray *mergedTypes = [NSMutableArray array];
            NSMutableDictionary *mergedValues = [NSMutableDictionary dictionary];
            for (id type in currentTypes)
                if ([type isKindOfClass:[NSString class]] &&
                    ![mergedTypes containsObject:type])
                    [mergedTypes addObject:type];
            for (id type in desiredTypes)
                if ([type isKindOfClass:[NSString class]] &&
                    ![mergedTypes containsObject:type])
                    [mergedTypes addObject:type];
            if (mergedTypes.count > PB_SERVICE_MAX_TYPES)
                return EFBIG;
            [mergedValues addEntriesFromDictionary:currentValues ?: @{}];
            [mergedValues addEntriesFromDictionary:desiredValues ?: @{}];
            NSArray *desiredItems = [desiredObject objectForKey:@"items"];
            NSArray *storedItems = [desiredItems isKindOfClass:[NSArray class]] &&
                desiredItems.count != 0 ? desiredItems :
                ([currentObject objectForKey:@"items"] ?: @[]);
            NSDictionary *mergedObject = @{@"types": mergedTypes,
                @"values": mergedValues, @"items": storedItems};
            finalPayload = [NSPropertyListSerialization
                dataWithPropertyList:mergedObject
                format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
            finalTypeCount = (uint32_t)mergedTypes.count;
        }
    }
    if (finalPayload == nil || finalPayload.length > PB_SERVICE_MAX_BYTES)
        return EFBIG;
    write->committedPayload = finalPayload;
    *replacementSize = finalPayload.length;
    *replacement = *replacementSize == 0 ? NULL : malloc(*replacementSize);
    if (*replacementSize != 0 && *replacement == NULL)
        return ENOMEM;
    if (*replacementSize != 0)
        memcpy(*replacement, finalPayload.bytes, *replacementSize);
    *replacementTypeCount = finalTypeCount;
    *replacementGeneration = write->proposedGeneration > generation
        ? write->proposedGeneration : generation;
    return 0;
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
- (void)_persist;
- (void)_reload;
@end

@interface NSPasteboardItem (NSPasteboardStorage)
- (NSMutableDictionary *)_values;
@end

@implementation NSPasteboardItem
- (void)_recordType:(NSString *)type
{
    NSMutableArray *order = objc_getAssociatedObject(self,
        &NSPasteboardItemTypeOrderKey);
    if (order == nil) {
        order = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(self, &NSPasteboardItemTypeOrderKey, order,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (![order containsObject:type])
        [order addObject:type];
}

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
    NSMutableArray *types = [NSMutableArray arrayWithArray:
        objc_getAssociatedObject(self, &NSPasteboardItemTypeOrderKey) ?: @[]];
    for (id type in [self _values].allKeys)
        if (![types containsObject:type])
            [types addObject:type];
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
    for (NSString *type in validTypes)
        [self _recordType:type];
    return YES;
}
- (BOOL)setData:(NSData *)data forType:(NSString *)type
{
    if (![data isKindOfClass:[NSData class]] ||
        ![type isKindOfClass:[NSString class]])
        return NO;
    [[self _values] setObject:[data copy] forKey:type];
    [self _recordType:type];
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
    [self _recordType:type];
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

- (void)_persist
{
    if ([objc_getAssociatedObject(self, &NSPasteboardLocalOnlyKey) boolValue])
        return;
    NSArray *types = _cachedTypeNames ?: @[];
    NSDictionary *values = (NSDictionary *)_pboard ?: @{};
    NSMutableArray *items = [[NSMutableArray alloc] init];
    for (NSPasteboardItem *item in _pasteboardItems ?: @[]) {
        [items addObject:@{@"types": item.types ?: @[],
                           @"values": [item _values] ?: @{}}];
    }
    NSDictionary *payloadObject = @{@"types": types, @"values": values,
                                    @"items": items};
    NSData *payload = [NSPropertyListSerialization dataWithPropertyList:payloadObject
        format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
    if (payload == nil || payload.length > PB_SERVICE_MAX_BYTES ||
        types.count > PB_SERVICE_MAX_TYPES)
        return;
    NSPasteboardServiceWrite write = {payload, (uint32_t)types.count,
        (uint64_t)(unsigned int)_gen,
        [objc_getAssociatedObject(self, &NSPasteboardReplaceContentsKey) boolValue],
        nil};
    uint64_t generation = 0;
    if (pb_service_transact(NSPasteboardTemporaryDirectory(), getuid(),
            [(NSString *)_owners UTF8String], NSPasteboardServiceReplace, &write,
            &generation) == 0) {
        _gen = (int)generation;
        NSPropertyListFormat format = NSPropertyListBinaryFormat_v1_0;
        NSDictionary *committed = [NSPropertyListSerialization
            propertyListWithData:write.committedPayload
            options:NSPropertyListImmutable format:&format error:NULL];
        if ([committed isKindOfClass:[NSDictionary class]] &&
            [[committed objectForKey:@"types"] isKindOfClass:[NSArray class]] &&
            [[committed objectForKey:@"values"] isKindOfClass:[NSDictionary class]]) {
            _cachedTypeNames = [[committed objectForKey:@"types"] mutableCopy];
            _pboard = [[committed objectForKey:@"values"] mutableCopy];
            [NSPasteboardTypeOrder(self) removeAllObjects];
            [NSPasteboardTypeOrder(self) addObjectsFromArray:_cachedTypeNames];
        }
    }
    objc_setAssociatedObject(self, &NSPasteboardReplaceContentsKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)_reload
{
    if ([objc_getAssociatedObject(self, &NSPasteboardLocalOnlyKey) boolValue])
        return;
    PBServiceRecord record;
    int result = pb_service_read(NSPasteboardTemporaryDirectory(), getuid(),
                                 [(NSString *)_owners UTF8String], &record);
    if (result != 0 || record.generation == (uint64_t)(unsigned int)_gen) {
        if (result == 0)
            pb_service_record_dispose(&record);
        return;
    }
    NSData *data = [NSData dataWithBytes:record.payload length:record.payload_size];
    uint64_t generation = record.generation;
    pb_service_record_dispose(&record);
    NSPropertyListFormat format = NSPropertyListBinaryFormat_v1_0;
    NSDictionary *payload = [NSPropertyListSerialization propertyListWithData:data
        options:NSPropertyListImmutable format:&format error:NULL];
    if (![payload isKindOfClass:[NSDictionary class]] ||
        ![[payload objectForKey:@"types"] isKindOfClass:[NSArray class]] ||
        ![[payload objectForKey:@"values"] isKindOfClass:[NSDictionary class]])
        return;
    NSArray *types = [payload objectForKey:@"types"];
    NSDictionary *values = [payload objectForKey:@"values"];
    NSArray *storedItems = [payload objectForKey:@"items"];
    if (types.count > PB_SERVICE_MAX_TYPES ||
        (storedItems != nil && ![storedItems isKindOfClass:[NSArray class]]) ||
        storedItems.count > PB_SERVICE_MAX_TYPES)
        return;
    NSMutableArray *items = [[NSMutableArray alloc] init];
    for (id storedItem in storedItems ?: @[]) {
        if (![storedItem isKindOfClass:[NSDictionary class]])
            return;
        NSArray *itemTypes = [storedItem objectForKey:@"types"];
        NSDictionary *itemValues = [storedItem objectForKey:@"values"];
        if (![itemTypes isKindOfClass:[NSArray class]] ||
            ![itemValues isKindOfClass:[NSDictionary class]] ||
            itemTypes.count > PB_SERVICE_MAX_TYPES)
            return;
        NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
        for (id type in itemTypes) {
            id value = [itemValues objectForKey:type];
            if ([value isKindOfClass:[NSData class]])
                [item setData:value forType:type];
            else if ([value isKindOfClass:[NSString class]])
                [item setString:value forType:type];
            else if (value != nil)
                [item setPropertyList:value forType:type];
        }
        [items addObject:item];
    }
    _gen = (int)generation;
    _cachedTypeNames = [types mutableCopy];
    _pboard = [values mutableCopy];
    _pasteboardItems = items.count != 0 ? [items copy] : nil;
    [NSPasteboardTypeOrder(self) removeAllObjects];
    [NSPasteboardTypeOrder(self) addObjectsFromArray:_cachedTypeNames];
    [NSPasteboardTypeOwners(self) removeAllObjects];
    _cachedTypeNameChangeCount = -1;
}

- (id)_valueForType:(NSString *)type
{
    id value = nil;
    id owner = nil;
    NSArray *items = nil;
    @synchronized (self) {
        [self _reload];
        value = [(NSDictionary *)_pboard objectForKey:type];
        if (value == nil && [_cachedTypeNames containsObject:type])
            owner = [NSPasteboardTypeOwners(self) objectForKey:type];
        if (value == nil && owner == nil)
            items = [_pasteboardItems copy];
    }
    for (NSPasteboardItem *item in items) {
        if ([item.types containsObject:type]) {
            value = [item dataForType:type];
            if (value != nil) {
                @synchronized (self) {
                    [(NSMutableDictionary *)_pboard setObject:value forKey:type];
                    [self _persist];
                }
                return value;
            }
        }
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
        @try {
            if ([owner respondsToSelector:@selector(pasteboard:provideDataForType:)])
                [owner pasteboard:self provideDataForType:type];
        } @finally {
            @synchronized (requests) {
                [requests removeObject:type];
            }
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
    if (!NSPasteboardValidName(name))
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
            [pasteboard _reload];
        }
        return pasteboard;
    }
}

- (NSString *)name { return _owners; }
- (long long)changeCount
{
    @synchronized (self) {
        [self _reload];
        return _gen;
    }
}

- (NSArray *)types
{
    @synchronized (self) {
        [self _reload];
        return [_cachedTypeNames copy] ?: @[];
    }
}

- (long long)clearContents
{
    @synchronized (self) {
        [self _reload];
        [(NSMutableDictionary *)_pboard removeAllObjects];
        _pasteboardItems = nil;
        _cachedTypeNames = nil;
        [NSPasteboardTypeOrder(self) removeAllObjects];
        [NSPasteboardTypeOwners(self) removeAllObjects];
        [objc_getAssociatedObject(self, &NSPasteboardProviderRequestKey)
            removeAllObjects];
        _gen++;
        _cachedTypeNameChangeCount = -1;
        objc_setAssociatedObject(self, &NSPasteboardReplaceContentsKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self _persist];
        return _gen;
    }
}

- (long long)prepareForNewContentsWithOptions:(unsigned long long)options
{
    // Tahoe 26.5 tests only bit 0, forwarding it to
    // CFPasteboardMakeGenerationLocalOnly. Other bits are ignored there.
    objc_setAssociatedObject(self, &NSPasteboardLocalOnlyKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    long long generation = [self declareTypes:@[] owner:nil];
    objc_setAssociatedObject(self, &NSPasteboardLocalOnlyKey,
                             (options & 1u) ? @YES : nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // TODO: Reproduce CFPasteboard's local-only lifetime rules without its private service.
    return generation;
}

- (long long)declareTypes:(NSArray *)types owner:(id)owner
{
    NSArray *safeTypes = NSPasteboardUniqueTypes(types);
    @synchronized (self) {
        [self _reload];
        [(NSMutableDictionary *)_pboard removeAllObjects];
        _pasteboardItems = nil;
        _cachedTypeNames = safeTypes;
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
        objc_setAssociatedObject(self, &NSPasteboardReplaceContentsKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self _persist];
        return _gen;
    }
}

- (long long)addTypes:(NSArray *)types owner:(id)owner
{
    @synchronized (self) {
        [self _reload];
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
            [self _persist];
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
            (void)pb_service_remove(NSPasteboardTemporaryDirectory(), getuid(),
                                    [(NSString *)_owners UTF8String]);
        }
    }
}

- (BOOL)setData:(NSData *)data forType:(NSString *)type
{
    if (![data isKindOfClass:[NSData class]] ||
        ![type isKindOfClass:[NSString class]])
        return NO;
    @synchronized (self) {
        [self _reload];
        BOOL isNewType = ![_cachedTypeNames containsObject:type];
        [(NSMutableDictionary *)_pboard setObject:[data copy] forKey:type];
        _cachedTypeNames = NSPasteboardRecordedTypeNames(_cachedTypeNames, type);
        NSPasteboardAddOrderedType(self, type);
        [NSPasteboardTypeOwners(self) removeObjectForKey:type];
        if (isNewType)
            _gen++;
        _cachedTypeNameChangeCount = -1;
        [self _persist];
    }
    return YES;
}

- (BOOL)setString:(NSString *)string forType:(NSString *)type
{
    if (![string isKindOfClass:[NSString class]] ||
        ![type isKindOfClass:[NSString class]])
        return NO;
    if ([type isEqualToString:@"public.file-url"]) {
        NSURL *url = [NSURL URLWithString:string];
        if (url != nil)
            return [self setPropertyList:[url absoluteString] forType:type];
    }
    @synchronized (self) {
        [self _reload];
        BOOL isNewType = ![_cachedTypeNames containsObject:type];
        [(NSMutableDictionary *)_pboard setObject:[string copy] forKey:type];
        _cachedTypeNames = NSPasteboardRecordedTypeNames(_cachedTypeNames, type);
        NSPasteboardAddOrderedType(self, type);
        [NSPasteboardTypeOwners(self) removeObjectForKey:type];
        if (isNewType)
            _gen++;
        _cachedTypeNameChangeCount = -1;
        [self _persist];
    }
    return YES;
}

- (BOOL)setPropertyList:(id)propertyList forType:(NSString *)type
{
    if (propertyList == nil || ![type isKindOfClass:[NSString class]] ||
        ![NSPropertyListSerialization propertyList:propertyList
                                isValidForFormat:NSPropertyListBinaryFormat_v1_0])
        return NO;
    @synchronized (self) {
        [self _reload];
        BOOL isNewType = ![_cachedTypeNames containsObject:type];
        [(NSMutableDictionary *)_pboard setObject:propertyList forKey:type];
        _cachedTypeNames = NSPasteboardRecordedTypeNames(_cachedTypeNames, type);
        NSPasteboardAddOrderedType(self, type);
        [NSPasteboardTypeOwners(self) removeObjectForKey:type];
        if (isNewType)
            _gen++;
        _cachedTypeNameChangeCount = -1;
        [self _persist];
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
    [self _reload];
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
        [self _persist];
    }
    return YES;
}

- (NSArray<NSPasteboardItem *> *)pasteboardItems
{
    @synchronized (self) {
        [self _reload];
        return [_pasteboardItems copy] ?: @[];
    }
}

- (unsigned long long)indexOfPasteboardItem:(NSPasteboardItem *)item
{
    if (item == nil)
        return NSNotFound;
    NSArray<NSPasteboardItem *> *items = self.pasteboardItems;
    NSUInteger index = [items indexOfObjectIdenticalTo:item];
    return index == NSNotFound ? NSNotFound : (unsigned long long)index;
}

@end
