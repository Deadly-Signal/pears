// SPDX-License-Identifier: MIT
#import <AppKit/NSClassSwapper.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSException.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

@implementation NSClassSwapper
- (instancetype)init { return [super init]; }
- (NSString *)className { return className; }
- (void)setClassName:(NSString *)name { if (className != name) className = [name copy]; }
- (id)template { return template; }
- (void)setTemplate:(id)value { template = value; }
- (id)nibInstantiate
{
    id source = template;
    if ([source respondsToSelector:@selector(nibInstantiate)])
        source = [source nibInstantiate];
    if (source == nil)
        return nil;
    Class cls = [className isKindOfClass:[NSString class]] ?
        NSClassFromString(className) : Nil;
    if (cls == Nil || [source isKindOfClass:cls])
        return source;
    id replacement = nil;
    @try {
        replacement = [[cls alloc] init];
        if ([source respondsToSelector:@selector(encodeWithCoder:)] &&
            [replacement respondsToSelector:@selector(setValue:forKey:)]) {
            // TODO: Recreate AppKit's private object-instantiator state transfer;
            // this fallback can only copy matching public KVC properties.
            for (NSString *key in @[@"frame", @"bounds", @"hidden",
                                    @"enabled", @"title", @"representedObject"]) {
                id value = [source valueForKey:key];
                if (value != nil)
                    [replacement setValue:value forKey:key];
            }
        }
    } @catch (__unused NSException *exception) {
        return source;
    }
    return replacement ?: source;
}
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
        template = [coder decodeObjectForKey:@"NSTemplate"] ?:
            [coder decodeObjectForKey:@"NSClassTemplate"];
    }
    return self;
}
@end
