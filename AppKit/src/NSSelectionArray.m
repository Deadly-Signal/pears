// SPDX-License-Identifier: MIT
#import <AppKit/NSSelectionArray.h>
#import <Foundation/NSException.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PearsSelectionKey;
static NSArray *PearsSelection(NSSelectionArray *array) {
    NSArray *items=objc_getAssociatedObject(array,&PearsSelectionKey);
    return items ?: @[];
}
@implementation NSSelectionArray
+ (instancetype)arrayWithArray:(NSArray *)array { return [[self alloc] initWithArray:array]; }
+ (instancetype)arrayWithRange:(NSRange)range { return [[self alloc] initWithRange:range]; }
+ (instancetype)arrayWithIndexes:(NSIndexSet *)indexes { return [[self alloc] initWithIndexes:indexes]; }
+ (instancetype)arrayWithRanges:(const NSRange *)ranges count:(NSUInteger)count { return [[self alloc] initWithRanges:ranges count:count]; }
- (instancetype)initWithArray:(NSArray *)array {
    if ((self=[super init])) { NSArray *copy=[array copy]; _count=copy.count; objc_setAssociatedObject(self,&PearsSelectionKey,copy,OBJC_ASSOCIATION_RETAIN_NONATOMIC); } return self;
}
- (instancetype)initWithObjects:(const id [])objects count:(NSUInteger)count {
    if ((self=[super init])) { NSArray *items=[[NSArray alloc] initWithObjects:objects count:count]; _count=items.count; objc_setAssociatedObject(self,&PearsSelectionKey,items,OBJC_ASSOCIATION_RETAIN_NONATOMIC); } return self;
}
- (instancetype)initWithRange:(NSRange)range {
    NSMutableArray *a=[NSMutableArray arrayWithCapacity:range.length];
    for (NSUInteger i=0;i<range.length;i++) [a addObject:@(range.location+i)];
    return [self initWithArray:a];
}
- (instancetype)initWithIndexes:(NSIndexSet *)indexes {
    NSMutableArray *a=[NSMutableArray arrayWithCapacity:indexes.count];
    [indexes enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *stop) { (void)stop; [a addObject:@(idx)]; }];
    return [self initWithArray:a];
}
- (instancetype)initWithRanges:(const NSRange *)ranges count:(NSUInteger)count {
    NSMutableArray *a=[NSMutableArray array];
    for (NSUInteger i=0;i<count;i++) for (NSUInteger j=0;j<ranges[i].length;j++) [a addObject:@(ranges[i].location+j)];
    return [self initWithArray:a];
}
- (NSUInteger)count { return _count; }
- (id)objectAtIndex:(NSUInteger)index { return [PearsSelection(self) objectAtIndex:index]; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (BOOL)isEqualToArray:(NSArray *)array { return [PearsSelection(self) isEqualToArray:array]; }
- (NSRange)rangeAtIndex:(NSUInteger)index {
    if (index>=_count) [NSException raise:NSRangeException format:@"range index out of bounds"];
    NSUInteger start=[PearsSelection(self)[index] unsignedIntegerValue], end=start+1;
    while (end<_count && [PearsSelection(self)[end] unsignedIntegerValue]==start+(end-index)) end++;
    return NSMakeRange(start,end-index);
}
- (NSRange)firstRange { return _count ? [self rangeAtIndex:0] : NSMakeRange(NSNotFound,0); }
- (NSRange)lastRange {
    if (!_count) return NSMakeRange(NSNotFound,0);
    NSUInteger i=_count-1, start=[PearsSelection(self)[i] unsignedIntegerValue];
    while (i && [PearsSelection(self)[i-1] unsignedIntegerValue]+1==start) { i--; start--; }
    return NSMakeRange(start,_count-i);
}
- (NSRange)maximumRange {
    if (!_count) return NSMakeRange(NSNotFound,0);
    NSUInteger first=[PearsSelection(self)[0] unsignedIntegerValue];
    NSUInteger last=[[PearsSelection(self) lastObject] unsignedIntegerValue];
    return NSMakeRange(first,last-first+1);
}
- (NSUInteger)indexOfFirstRangeContainingOrFollowing:(NSUInteger)value {
    NSUInteger i=0; for (NSNumber *n in PearsSelection(self)) { if (n.unsignedIntegerValue>=value) return i; i++; } return _count;
}
@end
