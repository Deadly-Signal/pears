// SPDX-License-Identifier: MIT
#import <AppKit/NSCustomResource.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSImageSymbolConfiguration.h>
#import <AppKit/NSSound.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <math.h>

@implementation NSCustomResource
- (instancetype)init { return [super init]; }
- (NSString *)className { return className; }
- (void)setClassName:(NSString *)value { if (className != value) className = [value copy]; }
- (NSString *)resourceName { return resourceName; }
- (void)setResourceName:(NSString *)value { if (resourceName != value) resourceName = [value copy]; }
- (NSString *)resourceCatalogName { return resourceCatalogName; }
- (void)setResourceCatalogName:(NSString *)value { if (resourceCatalogName != value) resourceCatalogName = [value copy]; }
- (NSNumber *)imageIsTemplate { return imageIsTemplate; }
- (void)setImageIsTemplate:(NSNumber *)value { if (imageIsTemplate != value) imageIsTemplate = [value copy]; }
- (NSImageSymbolConfiguration *)imageSymbolConfiguration { return imageSymbolConfiguration; }
- (void)setImageSymbolConfiguration:(NSImageSymbolConfiguration *)value { if (imageSymbolConfiguration != value) imageSymbolConfiguration = [value copy]; }
- (double)variableValue { return variableValue; }
- (void)setVariableValue:(double)value { variableValue = value; }
- (id)loadImageWithName:(NSString *)name { return [NSImage imageNamed:name ?: resourceName]; }
- (id)loadSoundWithName:(NSString *)name { return [NSSound soundNamed:name ?: resourceName]; }
- (id)loadCIImageWithName:(NSString *)name
{
    (void)name;
    // TODO: Load CIImage only when resource ownership exposes its source bundle.
    return nil;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:className forKey:@"NSClassName"];
    [coder encodeObject:resourceName forKey:@"NSResourceName"];
    [coder encodeObject:resourceCatalogName forKey:@"NSResourceCatalogName"];
    [coder encodeObject:imageIsTemplate forKey:@"NSImageIsTemplate"];
    [coder encodeObject:imageSymbolConfiguration forKey:@"NSImageSymbolConfiguration"];
    [coder encodeDouble:variableValue forKey:@"NSVariableValue"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self) {
        id value = [coder decodeObjectForKey:@"NSClassName"];
        if ([value isKindOfClass:[NSString class]]) className = [value copy];
        value = [coder decodeObjectForKey:@"NSResourceName"];
        if ([value isKindOfClass:[NSString class]]) resourceName = [value copy];
        value = [coder decodeObjectForKey:@"NSResourceCatalogName"];
        if ([value isKindOfClass:[NSString class]]) resourceCatalogName = [value copy];
        value = [coder decodeObjectForKey:@"NSImageIsTemplate"];
        if ([value isKindOfClass:[NSNumber class]]) imageIsTemplate = [value copy];
        value = [coder decodeObjectForKey:@"NSImageSymbolConfiguration"];
        if ([value isKindOfClass:[NSImageSymbolConfiguration class]])
            imageSymbolConfiguration = [value copy];
        double decodedValue = [coder decodeDoubleForKey:@"NSVariableValue"];
        if (isfinite(decodedValue)) variableValue = decodedValue;
    }
    return self;
}
@end
