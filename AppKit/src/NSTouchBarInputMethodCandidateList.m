// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarInputMethodCandidateList.h>
#import <AppKit/NSTouchBarInputMethodCandidate.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSSet.h>
@implementation NSTouchBarInputMethodCandidateList
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init { return [self initWithCandidates:@[] listType:0]; }
- (instancetype)initWithCandidates:(NSArray *)candidates listType:(long long)type {
    if ((self = [super init])) { _list = [candidates copy] ?: @[]; _listType = type; }
    return self;
}
- (NSArray *)list { return _list; }
- (void)setList:(NSArray *)v { _list = [v copy] ?: @[]; }
- (long long)listType { return _listType; }
- (void)setListType:(long long)v { _listType = v; }
- (unsigned long long)numberOfFixedWidthCandidates { return _numberOfFixedWidthCandidates; }
- (void)setNumberOfFixedWidthCandidates:(unsigned long long)v { _numberOfFixedWidthCandidates = v; }
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:_list forKey:@"list"]; [coder encodeInt64:_listType forKey:@"listType"]; [coder encodeInt64:(int64_t)_numberOfFixedWidthCandidates forKey:@"numberOfFixedWidthCandidates"];
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    if ((self = [super init])) { _list = [[coder decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [NSTouchBarInputMethodCandidate class], [NSString class], nil] forKey:@"list"] copy] ?: @[]; _listType = [coder decodeInt64ForKey:@"listType"]; _numberOfFixedWidthCandidates = (unsigned long long)[coder decodeInt64ForKey:@"numberOfFixedWidthCandidates"]; }
    return self;
}
@end
