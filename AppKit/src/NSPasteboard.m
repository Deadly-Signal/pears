// SPDX-License-Identifier: MIT
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSPropertyListSerialization.h>
#import <Foundation/NSURL.h>
#import <objc/runtime.h>

@interface NSObject (NSPasteboardDataProvider)
- (void)pasteboard:(id)pasteboard provideDataForType:(NSString *)type;
@end

@interface NSObject (NSPasteboardReadingTypes)
+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard;
@end

static NSMutableDictionary *NSPasteboardRegistry;
static NSString * const NSPasteboardGeneralName = @"NSGeneralPboard";
static char NSPasteboardTypeOwnersKey;
static char NSPasteboardTypeOrderKey;
static char NSPasteboardProviderRequestKey;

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
    @synchronized (self) {
        [(NSMutableDictionary *)_pboard removeAllObjects];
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
    @synchronized (self) {
        [(NSMutableDictionary *)_pboard removeAllObjects];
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

@end
