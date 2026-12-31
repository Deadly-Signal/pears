// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFormattingViewControllerFormattingStyle.h>

@implementation _NSTextFormattingViewControllerFormattingStyle
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init { return [self initWithStyleKey:@"" title:@"" attributes:@{}]; }
- (instancetype)initWithStyleKey:(NSString *)key title:(NSString *)aTitle attributes:(NSDictionary *)attrs {
    if ((self = [super init])) {
        styleKey = [key copy] ?: @"";
        title = [aTitle copy] ?: @"";
        attributes = [attrs copy] ?: @{};
    }
    return self;
}
- (NSString *)styleKey { return styleKey; }
- (NSString *)title { return title; }
- (NSDictionary *)attributes { return attributes; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (BOOL)isEqual:(id)object {
    return object == self || ([object isKindOfClass:[self class]] &&
        [self.styleKey isEqual:[object styleKey]] && [self.title isEqual:[object title]] &&
        [self.attributes isEqual:[object attributes]]);
}
- (NSUInteger)hash { return self.styleKey.hash ^ self.title.hash ^ self.attributes.hash; }
- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:self.styleKey forKey:@"styleKey"];
    [coder encodeObject:self.title forKey:@"title"];
    [coder encodeObject:self.attributes forKey:@"attributes"];
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    NSSet *classes = [NSSet setWithObjects:[NSDictionary class], [NSString class], [NSNumber class], [NSArray class], nil];
    return [self initWithStyleKey:[coder decodeObjectOfClass:[NSString class] forKey:@"styleKey"]
                            title:[coder decodeObjectOfClass:[NSString class] forKey:@"title"]
                       attributes:[coder decodeObjectOfClasses:classes forKey:@"attributes"]];
}
@end
