// SPDX-License-Identifier: MIT
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>

static NSMutableDictionary *NSPasteboardRegistry;
static NSString * const NSPasteboardGeneralName = @"NSGeneralPboard";

static id NSPasteboardRecordedTypeNames(id cachedTypeNames, NSString *type)
{
    NSMutableArray *declared = cachedTypeNames;
    if (declared == nil)
        declared = [[NSMutableArray alloc] init];
    if (![declared containsObject:type])
        [declared addObject:type];
    return declared;
}

@implementation NSPasteboard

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
    return [_cachedTypeNames copy] ?: @[];
}

- (long long)clearContents
{
    [(NSMutableDictionary *)_pboard removeAllObjects];
    _cachedTypeNames = nil;
    _gen++;
    _cachedTypeNameChangeCount = -1;
    return _gen;
}

- (long long)declareTypes:(NSArray *)types owner:(id)owner
{
    (void)owner;
    NSMutableDictionary *contents = (NSMutableDictionary *)_pboard;
    [contents removeAllObjects];
    NSMutableArray *declared = [[NSMutableArray alloc] init];
    for (NSString *type in types)
        if ([type isKindOfClass:[NSString class]] &&
            ![declared containsObject:type])
            [declared addObject:type];
    _cachedTypeNames = declared;
    _gen++;
    _cachedTypeNameChangeCount = -1;
    return _gen;
}

- (BOOL)setData:(NSData *)data forType:(NSString *)type
{
    if (data == nil || type == nil)
        return NO;
    [(NSMutableDictionary *)_pboard setObject:data forKey:type];
    _cachedTypeNames = NSPasteboardRecordedTypeNames(_cachedTypeNames, type);
    _gen++;
    _cachedTypeNameChangeCount = -1;
    return YES;
}

- (BOOL)setString:(NSString *)string forType:(NSString *)type
{
    if (string == nil || type == nil)
        return NO;
    [(NSMutableDictionary *)_pboard setObject:string forKey:type];
    _cachedTypeNames = NSPasteboardRecordedTypeNames(_cachedTypeNames, type);
    _gen++;
    _cachedTypeNameChangeCount = -1;
    return YES;
}

- (BOOL)setPropertyList:(id)propertyList forType:(NSString *)type
{
    if (propertyList == nil || type == nil)
        return NO;
    [(NSMutableDictionary *)_pboard setObject:propertyList forKey:type];
    _cachedTypeNames = NSPasteboardRecordedTypeNames(_cachedTypeNames, type);
    _gen++;
    _cachedTypeNameChangeCount = -1;
    return YES;
}

- (id)dataForType:(NSString *)type
{
    id value = [(NSDictionary *)_pboard objectForKey:type];
    return [value isKindOfClass:[NSData class]] ? value : nil;
}

- (NSString *)stringForType:(NSString *)type
{
    id value = [(NSDictionary *)_pboard objectForKey:type];
    return [value isKindOfClass:[NSString class]] ? value : nil;
}

- (id)propertyListForType:(NSString *)type
{
    id value = [(NSDictionary *)_pboard objectForKey:type];
    return value;
}

- (NSString *)availableTypeFromArray:(NSArray *)types
{
    for (NSString *type in types)
        if ([_cachedTypeNames containsObject:type])
            return type;
    return nil;
}

@end
