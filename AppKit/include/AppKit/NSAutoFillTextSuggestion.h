// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSDictionary, NSString;

@interface NSAutoFillTextSuggestion : NSObject {
@protected
    NSDictionary *_contents;
}
@property (readonly, copy, nonatomic) NSDictionary *contents;
+ (instancetype)autoFillSuggestionWithContents:(NSDictionary *)contents;
- (instancetype)initWithContents:(NSDictionary *)contents;
- (NSString *)string;
- (NSString *)displayString;
- (NSString *)inputTextRepresentation;
- (BOOL)isValid;
@end
