// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char NSNibExternalPlaceholderMapKey;
@interface NSNibExternalObjectPlaceholder (PearsMapping)
+ (NSMutableDictionary *)_mapForCoder:(id)coder create:(BOOL)create;
@end
@implementation NSNibExternalObjectPlaceholder
+ (NSMutableDictionary *)_mapForCoder:(id)coder create:(BOOL)create
{
    NSMutableDictionary *map = objc_getAssociatedObject(coder, &NSNibExternalPlaceholderMapKey);
    if (!map && create) {
        map = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(coder, &NSNibExternalPlaceholderMapKey, map, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return map;
}
+ (void)addMappingFromIdentifier:(id)identifier toEntry:(id)entry forCoder:(id)coder
{ if (identifier && entry && coder) [self _mapForCoder:coder create:YES][identifier] = entry; }
+ (void)addMappings:(id)mappings forCoder:(id)coder
{ if ([mappings isKindOfClass:[NSDictionary class]]) [[self _mapForCoder:coder create:YES] addEntriesFromDictionary:mappings]; }
+ (id)mappedEntryForCoder:(id)coder withIdentifier:(id)identifier
{ return identifier ? [self _mapForCoder:coder create:NO][identifier] : nil; }
+ (void)removeMappingForCoder:(id)coder withIdentifier:(id)identifier
{ if (identifier) [[self _mapForCoder:coder create:NO] removeObjectForKey:identifier]; }
+ (void)removeMappingsForCoder:(id)coder
{ if (coder) objc_setAssociatedObject(coder, &NSNibExternalPlaceholderMapKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSString *)externalObjectPlaceholderIdentifier { return _externalObjectPlaceholderIdentifier; }
- (void)setExternalObjectPlaceholderIdentifier:(NSString *)value
{ if (_externalObjectPlaceholderIdentifier != value) _externalObjectPlaceholderIdentifier = [value copy]; }
- (void)encodeWithCoder:(id)coder
{ [coder encodeObject:_externalObjectPlaceholderIdentifier forKey:@"NSExternalObjectPlaceholderIdentifier"]; }
- (instancetype)initWithCoder:(id)coder
{
    self = [super init];
    if (self) _externalObjectPlaceholderIdentifier = [[coder decodeObjectForKey:@"NSExternalObjectPlaceholderIdentifier"] copy];
    id entry = [[self class] mappedEntryForCoder:coder withIdentifier:_externalObjectPlaceholderIdentifier];
    return entry ? entry : self;
}
@end
