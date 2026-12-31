// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSArray;
@interface _NSLocalizedIndexedCollation : NSObject
+ (instancetype)currentCollation;
- (long long)sectionForObject:(id)object collationStringSelector:(SEL)selector;
- (long long)sectionTitleIndexForTitle:(id)title;
- (NSArray *)sectionTitles;
- (NSArray *)sortedArrayFromArray:(NSArray *)array collationStringSelector:(SEL)selector;
@end
