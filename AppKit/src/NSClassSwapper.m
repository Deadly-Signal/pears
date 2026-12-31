// SPDX-License-Identifier: MIT
#import <AppKit/NSClassSwapper.h>
#import <Foundation/NSString.h>

@implementation NSClassSwapper
- (instancetype)init { return [super init]; }
- (NSString *)className { return className; }
- (void)setClassName:(NSString *)name { if (className != name) className = [name copy]; }
- (id)template { return template; }
- (void)setTemplate:(id)value { template = value; }
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:className forKey:@"NSClassName"];
    [coder encodeObject:template forKey:@"NSTemplate"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self) {
        className = [[coder decodeObjectForKey:@"NSClassName"] copy];
        template = [coder decodeObjectForKey:@"NSTemplate"];
    }
    return self;
}
@end
