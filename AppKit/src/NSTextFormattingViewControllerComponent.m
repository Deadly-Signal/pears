// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFormattingViewControllerComponent.h>

@implementation _NSTextFormattingViewControllerComponent
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init { return [self initWithComponentKey:@"" preferredSize:0]; }
- (instancetype)initWithComponentKey:(NSString *)key { return [self initWithComponentKey:key preferredSize:0]; }
- (instancetype)initWithComponentKey:(NSString *)key preferredSize:(long long)size {
    if ((self = [super init])) { componentKey = [key copy] ?: @""; preferredSize = size; }
    return self;
}
- (NSString *)componentKey { return componentKey; }
- (long long)preferredSize { return preferredSize; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (BOOL)isEqual:(id)object {
    if (object == self) return YES;
    if (![object isKindOfClass:[self class]]) return NO;
    _NSTextFormattingViewControllerComponent *other = object;
    return preferredSize == other->preferredSize && [componentKey isEqual:other->componentKey];
}
- (NSUInteger)hash { return componentKey.hash ^ (NSUInteger)preferredSize; }
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:componentKey forKey:@"componentKey"];
    [coder encodeInt64:preferredSize forKey:@"preferredSize"];
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    NSString *key = [coder decodeObjectOfClass:[NSString class] forKey:@"componentKey"];
    return [self initWithComponentKey:key preferredSize:[coder decodeInt64ForKey:@"preferredSize"]];
}
@end
