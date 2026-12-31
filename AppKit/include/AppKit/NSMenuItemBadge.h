// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@interface NSMenuItemBadge : NSObject <NSCopying> {
@private
    signed char _usesPreferredLocalization;
    long long _itemCount;
    long long _type;
    NSString *_customStringValue;
    NSString *_stringValue;
}
+ (instancetype)alertsWithCount:(long long)count;
+ (instancetype)newItemsWithCount:(long long)count;
+ (instancetype)updatesWithCount:(long long)count;
- (instancetype)initWithString:(NSString *)string;
- (instancetype)initWithCount:(long long)count;
- (instancetype)initWithCount:(long long)count type:(long long)type;
- (instancetype)initWithCount:(long long)count type:(long long)type
    usingPreferredLocalization:(signed char)localization;
@property (copy) NSString *stringValue;
@property (readonly) signed char isEmpty;
@property (readonly) long long itemCount;
@property (readonly) long long type;
@end
