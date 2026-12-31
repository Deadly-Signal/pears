// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFormattingViewControllerComponentGroup.h>
#import <AppKit/NSTextFormattingViewControllerComponent.h>

@implementation _NSTextFormattingViewControllerComponentGroup
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init { return [self initWithComponents:@[]]; }
- (instancetype)initWithComponents:(NSArray *)items {
    if ((self = [super init])) components = [items copy] ?: @[];
    return self;
}
- (instancetype)initWithComponentKeys:(NSArray<NSString *> *)keys {
    NSMutableArray *items = [NSMutableArray array];
    for (id key in keys) if ([key isKindOfClass:[NSString class]])
        [items addObject:[[_NSTextFormattingViewControllerComponent alloc] initWithComponentKey:key]];
    return [self initWithComponents:items];
}
- (NSArray *)components { return components; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (BOOL)isEqual:(id)object { return object == self || ([object isKindOfClass:[self class]] && [self.components isEqual:[object components]]); }
- (NSUInteger)hash { return self.components.hash; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:self.components forKey:@"components"]; }
- (instancetype)initWithCoder:(NSCoder *)coder {
    NSSet *classes = [NSSet setWithObjects:[NSArray class], [_NSTextFormattingViewControllerComponent class], nil];
    return [self initWithComponents:[coder decodeObjectOfClasses:classes forKey:@"components"] ?: @[]];
}
@end
