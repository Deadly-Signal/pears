// SPDX-License-Identifier: MIT
#import <AppKit/NSApplicationExtensionItem.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

@implementation NSApplicationExtensionItem
+ (BOOL)supportsSecureCoding { return YES; }
- (id)init {
    if ((self = [super init])) _storageDictionary = [[NSMutableDictionary alloc] init];
    return self;
}
- (NSMutableDictionary *)_values {
    if (_storageDictionary == nil) _storageDictionary = [[NSMutableDictionary alloc] init];
    return _storageDictionary;
}
- (id)_get:(NSString *)key { return [[self _values] objectForKey:key]; }
- (void)_set:(id)value key:(NSString *)key {
    if (value == nil) [[self _values] removeObjectForKey:key];
    else [[self _values] setObject:value forKey:key];
}
- (NSString *)titleText { return [self _get:@"titleText"]; }
- (void)setTitleText:(NSString *)value { [self _set:[value copy] key:@"titleText"]; }
- (NSString *)contentText { return [self _get:@"contentText"]; }
- (void)setContentText:(NSString *)value { [self _set:[value copy] key:@"contentText"]; }
- (NSArray *)photoAssets { return [self _get:@"photoAssets"]; }
- (void)setPhotoAssets:(NSArray *)value { [self _set:[value copy] key:@"photoAssets"]; }
- (NSArray *)videoAssets { return [self _get:@"videoAssets"]; }
- (void)setVideoAssets:(NSArray *)value { [self _set:[value copy] key:@"videoAssets"]; }
- (NSArray *)attachments { return [self _get:@"attachments"]; }
- (void)setAttachments:(NSArray *)value { [self _set:[value copy] key:@"attachments"]; }
- (NSArray *)links { return [self _get:@"links"]; }
- (void)setLinks:(NSArray *)value { [self _set:[value copy] key:@"links"]; }
- (id)location { return [self _get:@"location"]; }
- (void)setLocation:(id)value { [self _set:value key:@"location"]; }
- (NSDictionary *)userInfo { return [self _get:@"userInfo"]; }
- (void)setUserInfo:(NSDictionary *)value { [self _set:[value copy] key:@"userInfo"]; }
- (id)copyWithZone:(NSZone *)zone {
    (void)zone;
    NSApplicationExtensionItem *copy = [[[self class] alloc] init];
    [copy->_storageDictionary addEntriesFromDictionary:[self _values]];
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:[self _values] forKey:@"storageDictionary"]; }
- (id)initWithCoder:(NSCoder *)coder {
    if ((self = [self init])) {
        NSDictionary *values = [coder decodeObjectForKey:@"storageDictionary"];
        if ([values isKindOfClass:[NSDictionary class]]) [_storageDictionary addEntriesFromDictionary:values];
    }
    return self;
}
@end
