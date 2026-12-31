// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
@interface NSTouchBarInputMethodCandidateList : NSObject <NSSecureCoding> {
@private
    NSArray *_list;
    long long _listType;
    unsigned long long _numberOfFixedWidthCandidates;
}
- (instancetype)initWithCandidates:(NSArray *)candidates listType:(long long)type;
@property (retain) NSArray *list;
@property long long listType;
@property unsigned long long numberOfFixedWidthCandidates;
@end
