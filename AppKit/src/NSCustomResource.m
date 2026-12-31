// SPDX-License-Identifier: MIT
#import <AppKit/NSCustomResource.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSImageSymbolConfiguration.h>
#import <AppKit/NSSound.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>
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
- (id)loadImageWithName:(NSString *)name
{
    NSString *resource = [name isKindOfClass:[NSString class]] && name.length != 0
        ? name : resourceName;
    return [resource isKindOfClass:[NSString class]] && resource.length != 0
        ? [NSImage imageNamed:resource] : nil;
}
- (id)loadSoundWithName:(NSString *)name
{
    NSString *resource = [name isKindOfClass:[NSString class]] && name.length != 0
        ? name : resourceName;
    return [resource isKindOfClass:[NSString class]] && resource.length != 0
        ? [NSSound soundNamed:resource] : nil;
}
- (id)loadCIImageWithName:(NSString *)name
{
    NSString *resource = [name isKindOfClass:[NSString class]] && name.length != 0
        ? name : resourceName;
    if (![resource isKindOfClass:[NSString class]] || resource.length == 0)
        return nil;
    // TODO: Resolve catalog-qualified assets after the catalog ownership and
    // bundle-selection contract is measured; plain bundle resources are supported.
    NSBundle *bundle = [NSBundle mainBundle];
    SEL pathSelector = sel_registerName("pathForResource:ofType:");
    if (![bundle respondsToSelector:pathSelector])
        return nil;
    NSString *path = ((id (*)(id, SEL, id, id))objc_msgSend)(
        bundle, pathSelector, resource, nil);
    if (![path isKindOfClass:[NSString class]] || path.length == 0)
        return nil;
    Class imageClass = NSClassFromString(@"CIImage");
    SEL selector = sel_registerName("imageWithContentsOfURL:");
    if (imageClass == Nil || ![imageClass respondsToSelector:selector])
        return nil;
    NSURL *url = [NSURL fileURLWithPath:path];
    return ((id (*)(id, SEL, id))objc_msgSend)(imageClass, selector, url);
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
