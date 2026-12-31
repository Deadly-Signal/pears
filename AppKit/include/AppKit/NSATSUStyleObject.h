// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSMutableArray, NSDictionary;
@interface NSATSUStyleObject : NSObject {
@private
    struct OpaqueATSUStyle *style;
    NSMutableArray *exclusives;
}
- (instancetype)initWithStyle:(struct OpaqueATSUStyle *)style;
- (struct OpaqueATSUStyle *)style;
- (NSMutableArray *)exclusives;
- (void)addFeatureDescriptions:(id)descriptions;
- (void)addVariationDescriptions:(id)descriptions;
- (void)setAttributes:(unsigned int *)attributes Values:(void *)values
           ValueSizes:(unsigned long long *)sizes Count:(unsigned long long)count;
- (void)merge:(struct OpaqueATSUStyle *)style;
- (void)mergeStyleInto:(id)style;
- (void)mergeAttributesInto:(id)attributes;
- (void)mergeFontFeaturesInto:(id)features;
- (void)mergeFontVariationsInto:(id)variations;
- (void)mergeInVariations:(struct OpaqueATSUStyle *)variations;
- (NSDictionary *)convertToDictionary;
- (BOOL)isTypeNotExclusive:(unsigned short)type;
- (void)typeIsNotExclusive:(unsigned short)type;
@end
