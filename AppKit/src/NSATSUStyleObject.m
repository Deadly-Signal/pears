// SPDX-License-Identifier: MIT
#import <AppKit/NSATSUStyleObject.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>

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
    (void)attributes; (void)values; (void)sizes; (void)count;
    // TODO: Map legacy ATSU attribute tags to CoreText attributes.
}
- (void)merge:(struct OpaqueATSUStyle *)other
{
    (void)other;
    // TODO: Merge legacy ATSU state after the style-to-CoreText mapping exists.
}
- (void)mergeStyleInto:(id)other { (void)other; }
- (void)mergeAttributesInto:(id)attributes { (void)attributes; }
- (void)mergeFontFeaturesInto:(id)features { (void)features; }
- (void)mergeFontVariationsInto:(id)variations { (void)variations; }
- (void)mergeInVariations:(struct OpaqueATSUStyle *)variations { (void)variations; }
- (NSDictionary *)convertToDictionary { return @{}; }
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
