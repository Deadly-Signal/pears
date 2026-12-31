// SPDX-License-Identifier: MIT
#import <AppKit/NSCustomObject.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSException.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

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
    @try {
        object = [[cls alloc] init];
    } @catch (__unused NSException *exception) {
        object = nil;
    }
    return object;
}
- (id)awakeAfterUsingCoder:(NSCoder *)coder
{
    (void)coder;
    return [self nibInstantiate] ?: self;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:className forKey:@"NSClassName"];
    [coder encodeObject:object forKey:@"NSObject"];
    [coder encodeObject:extension forKey:@"NSExtension"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self) {
        className = [[coder decodeObjectForKey:@"NSClassName"] copy];
        object = [coder decodeObjectForKey:@"NSObject"];
        extension = [coder decodeObjectForKey:@"NSExtension"];
    }
    return self;
}
@end
