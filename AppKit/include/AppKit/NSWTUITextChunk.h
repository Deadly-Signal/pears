// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSString;
@interface _NSWTUITextChunk : NSObject {
@private NSString *_identifier;
}
@property (nonatomic, readonly) NSString *identifier;
- (instancetype)initChunkWithIdentifier:(NSString *)identifier;
@end
