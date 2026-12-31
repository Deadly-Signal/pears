// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
@class NSCoder;
@interface NSTouchBarInputMethodCandidate : NSObject <NSSecureCoding> {
@private
    unsigned long long _identifier;
    NSString *_title;
    NSString *_surface;
    NSString *_annotation;
}
- (instancetype)initWithTitle:(NSString *)title;
- (instancetype)initWithTitle:(NSString *)title annotation:(NSString *)annotation;
@property unsigned long long identifier;
@property (copy) NSString *title;
@property (copy) NSString *surface;
@property (copy) NSString *annotation;
@property (readonly, nonatomic) signed char canCacheSize;
@property (readonly, nonatomic) NSString *stringIdentifier;
@end
