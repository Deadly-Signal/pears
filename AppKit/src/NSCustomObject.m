// SPDX-License-Identifier: MIT
#import <AppKit/NSCustomObject.h>
#import <Foundation/NSString.h>

@implementation NSCustomObject
- (instancetype)init
{
    self = [super init];
    return self;
}
- (NSString *)className { return className; }
- (void)setClassName:(NSString *)name
{
    if (className != name) className = [name copy];
}
- (id)object { return object; }
- (void)setObject:(id)value { object = value; }
- (id)nibInstantiate
{
    if (object) return object;
    Class cls = className ? NSClassFromString(className) : Nil;
    if (!cls) return nil;
    object = [[cls alloc] init];
    return object;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:className forKey:@"NSClassName"];
    [coder encodeObject:object forKey:@"NSObject"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self) {
        className = [[coder decodeObjectForKey:@"NSClassName"] copy];
        object = [coder decodeObjectForKey:@"NSObject"];
    }
    return self;
}
@end
