// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSArray, NSString, NSTextToken;

@interface NSTextTokensController : NSObject
@property (copy) NSArray *tokens;
@property (copy) NSString *untokenizedText;
- (void)replaceUntokenizedTextWithToken:(NSTextToken *)token;
@end
