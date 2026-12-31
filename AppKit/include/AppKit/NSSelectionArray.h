// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSArray.h>
#import <Foundation/NSIndexSet.h>
NS_ASSUME_NONNULL_BEGIN
@interface NSSelectionArray : NSArray {
@private NSUInteger _count;
}
+ (instancetype)arrayWithArray:(NSArray *)array;
+ (instancetype)arrayWithRange:(NSRange)range;
+ (instancetype)arrayWithIndexes:(NSIndexSet *)indexes;
+ (instancetype)arrayWithRanges:(const NSRange *)ranges count:(NSUInteger)count;
- (instancetype)initWithArray:(NSArray *)array;
- (instancetype)initWithRange:(NSRange)range;
- (instancetype)initWithIndexes:(NSIndexSet *)indexes;
- (instancetype)initWithRanges:(const NSRange *)ranges count:(NSUInteger)count;
- (NSRange)rangeAtIndex:(NSUInteger)index;
- (NSRange)firstRange;
- (NSRange)lastRange;
- (NSRange)maximumRange;
- (NSUInteger)indexOfFirstRangeContainingOrFollowing:(NSUInteger)index;
@end
NS_ASSUME_NONNULL_END
