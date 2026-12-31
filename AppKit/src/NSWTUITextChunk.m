// SPDX-License-Identifier: MIT
#import <AppKit/NSWTUITextChunk.h>
#import <Foundation/NSString.h>
@implementation _NSWTUITextChunk
- (instancetype)initChunkWithIdentifier:(NSString *)identifier { self = [super init]; if (self) _identifier = [identifier copy]; return self; }
- (NSString *)identifier { return _identifier; }
@end
