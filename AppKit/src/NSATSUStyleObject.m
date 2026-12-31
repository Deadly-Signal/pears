// SPDX-License-Identifier: MIT
#import <AppKit/NSATSUStyleObject.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSData.h>
#import <objc/runtime.h>
#include <stdint.h>

static char PearsATSUAttributesKey;

@implementation NSATSUStyleObject
- (instancetype)init { return [self initWithStyle:NULL]; }
- (instancetype)initWithStyle:(struct OpaqueATSUStyle *)value
{
    self = [super init];
    if (self != nil) {
        style = value;
        exclusives = [[NSMutableArray alloc] init];
    }
    return self;
}
- (struct OpaqueATSUStyle *)style { return style; }
- (NSMutableArray *)exclusives { return exclusives; }
- (void)addFeatureDescriptions:(id)descriptions
{
    if ([descriptions isKindOfClass:[NSArray class]])
        [exclusives addObjectsFromArray:descriptions];
}
- (void)addVariationDescriptions:(id)descriptions { [self addFeatureDescriptions:descriptions]; }
- (void)setAttributes:(unsigned int *)attributes Values:(void *)values
           ValueSizes:(unsigned long long *)sizes Count:(unsigned long long)count
{
    if (count == 0 || attributes == NULL || values == NULL || sizes == NULL ||
        count > (unsigned long long)(SIZE_MAX / sizeof(unsigned int)))
        return;
    size_t totalSize = 0;
    for (unsigned long long index = 0; index < count; index++) {
        if (sizes[index] > (unsigned long long)NSUIntegerMax ||
            sizes[index] > (unsigned long long)(SIZE_MAX - totalSize))
            return;
        totalSize += (size_t)sizes[index];
    }
    NSMutableDictionary *stored = objc_getAssociatedObject(self, &PearsATSUAttributesKey);
    if (stored == nil) {
        stored = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(self, &PearsATSUAttributesKey, stored,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    size_t offset = 0;
    for (unsigned long long index = 0; index < count; index++) {
        NSData *value = [NSData dataWithBytes:(const unsigned char *)values + offset
                                       length:(NSUInteger)sizes[index]];
        stored[[NSNumber numberWithUnsignedInt:attributes[index]]] = value;
        offset += (size_t)sizes[index];
    }
}
- (void)merge:(struct OpaqueATSUStyle *)other
{
    (void)other;
    // Opaque ATSU handles cannot be safely merged without the legacy text
    // backend; individually supplied attribute records remain available.
}
- (void)mergeStyleInto:(id)other { (void)other; }
- (void)mergeAttributesInto:(id)attributes { (void)attributes; }
- (void)mergeFontFeaturesInto:(id)features { (void)features; }
- (void)mergeFontVariationsInto:(id)variations { (void)variations; }
- (void)mergeInVariations:(struct OpaqueATSUStyle *)variations { (void)variations; }
- (NSDictionary *)convertToDictionary
{
    NSDictionary *attributes = objc_getAssociatedObject(self, &PearsATSUAttributesKey);
    return attributes == nil ? @{} : [attributes copy];
}
- (BOOL)isTypeNotExclusive:(unsigned short)type
{
    return ![exclusives containsObject:[NSNumber numberWithUnsignedShort:type]];
}
- (void)typeIsNotExclusive:(unsigned short)type
{
    NSNumber *value = [NSNumber numberWithUnsignedShort:type];
    [exclusives addObject:value];
}
- (void)dealloc { }
@end
