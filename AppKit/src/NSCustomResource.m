// SPDX-License-Identifier: MIT
#import <AppKit/NSCustomResource.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSImageSymbolConfiguration.h>
#import <AppKit/NSSound.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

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
    // TODO: Load Core Image resources through the nib's active bundle once the
    // resource-to-bundle ownership contract is available.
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
        className = [[coder decodeObjectForKey:@"NSClassName"] copy];
        resourceName = [[coder decodeObjectForKey:@"NSResourceName"] copy];
        resourceCatalogName = [[coder decodeObjectForKey:@"NSResourceCatalogName"] copy];
        imageIsTemplate = [[coder decodeObjectForKey:@"NSImageIsTemplate"] copy];
        imageSymbolConfiguration = [[coder decodeObjectForKey:@"NSImageSymbolConfiguration"] copy];
        variableValue = [coder decodeDoubleForKey:@"NSVariableValue"];
    }
    return self;
}
@end
