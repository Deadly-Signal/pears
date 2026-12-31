// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>

@interface NSCustomObject : NSObject <NSCoding> {
@private
    NSString *className;
    id object;
    id extension;
}
- (NSString *)className;
- (void)setClassName:(NSString *)name;
- (id)object;
- (void)setObject:(id)object;
- (id)nibInstantiate;
@end
