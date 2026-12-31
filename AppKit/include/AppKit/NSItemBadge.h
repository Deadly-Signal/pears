// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <AppKit/NSColor.h>

@interface NSItemBadge : NSObject <NSCopying> {
@private
    unsigned long long _count;
    NSColor *_badgeBackgroundColor;
    NSColor *_badgeForegroundColor;
    NSString *_text;
    NSColor *_backgroundColor;
    NSColor *_foregroundColor;
}
+ (instancetype)badgeWithCount:(long long)count;
+ (instancetype)badgeWithText:(NSString *)text;
+ (instancetype)indicatorBadge;
- (instancetype)initWithString:(NSString *)string;
- (instancetype)initWithCount:(unsigned long long)count;
@property (readonly, copy) NSString *stringValue;
@property (readonly, copy) NSString *text;
@property (retain, nonatomic) NSColor *backgroundColor;
@property (retain, nonatomic) NSColor *foregroundColor;
@end
