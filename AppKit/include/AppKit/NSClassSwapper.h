// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>

@interface NSClassSwapper : NSObject <NSCoding> {
@private
    NSString *className;
    id template;
}
- (NSString *)className;
- (void)setClassName:(NSString *)name;
- (id)template;
- (void)setTemplate:(id)value;
@end
