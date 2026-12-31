// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSFontCollection.h>

@interface NSMutableFontCollection : NSFontCollection
+ (instancetype)fontCollectionWithDescriptors:(NSArray *)descriptors;
+ (instancetype)fontCollectionWithLocale:(id)locale;
+ (instancetype)fontCollectionWithAllAvailableDescriptors;
- (void)addQueryForDescriptors:(NSArray *)descriptors;
- (void)removeQueryForDescriptors:(NSArray *)descriptors;
- (void)setQueryDescriptors:(NSArray *)descriptors;
- (void)setExclusionDescriptors:(NSArray *)descriptors;
- (void)setCollectionAttributes:(NSDictionary *)attributes;
@end
