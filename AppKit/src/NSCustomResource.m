// SPDX-License-Identifier: MIT
#import <AppKit/NSCustomResource.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSImageSymbolConfiguration.h>
#import <AppKit/NSSound.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSData.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSThread.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

@interface NSString (PearsCustomResourcePathExtension)
- (NSString *)pathExtension;
- (NSString *)stringByDeletingPathExtension;
@end

static NSString * const PearsResourceBundleStackKey =
    @"org.pearos.AppKit.NSCustomResource.imageBundleStack";

static NSArray *resource_search_bundles(void)
{
    NSMutableArray *bundles = [[NSMutableArray alloc] init];
    NSBundle *currentNib = [NSCustomResource bundleForCurrentNib];
    NSBundle *imageBundle = [NSCustomResource bundleForImageSearch];
    NSBundle *mainBundle = [NSBundle mainBundle];
    for (NSBundle *bundle in @[currentNib ?: (id)[NSNull null],
                               imageBundle ?: (id)[NSNull null],
                               mainBundle ?: (id)[NSNull null]]) {
        if ([bundle isKindOfClass:[NSBundle class]] &&
            ![bundles containsObject:bundle])
            [bundles addObject:bundle];
    }
    return bundles;
}

static NSString *resource_path(NSBundle *bundle, NSString *name)
{
    if (bundle == nil || name.length == 0)
        return nil;
    NSString *path = [bundle pathForResource:name ofType:@""];
    if (path != nil)
        return path;
    NSString *extension = [name pathExtension];
    if (extension.length > 0) {
        path = [bundle pathForResource:[name stringByDeletingPathExtension]
                                ofType:extension];
        if (path != nil)
            return path;
    }
    static NSString * const extensions[] = {
        @"png", @"pdf", @"tiff", @"tif", @"jpg", @"jpeg", @"gif", @"icns"
    };
    for (NSUInteger index = 0; index < sizeof(extensions) / sizeof(extensions[0]);
         index++) {
        path = [bundle pathForResource:name ofType:extensions[index]];
        if (path != nil)
            return path;
    }
    return nil;
}

@implementation NSCustomResource
+ (void)initialize {}
+ (NSBundle *)bundleForCurrentNib
{
    Class nibClass = NSClassFromString(@"NSNib");
    for (NSString *selectorName in @[@"_currentNib", @"currentNib"]) {
        SEL selector = NSSelectorFromString(selectorName);
        if (nibClass != Nil && [nibClass respondsToSelector:selector]) {
            id nib = ((id (*)(id, SEL))objc_msgSend)(nibClass, selector);
            for (NSString *bundleSelectorName in @[@"bundle", @"_bundle"]) {
                SEL bundleSelector = NSSelectorFromString(bundleSelectorName);
                if ([nib respondsToSelector:bundleSelector]) {
                    id bundle = ((id (*)(id, SEL))objc_msgSend)(nib, bundleSelector);
                    if ([bundle isKindOfClass:[NSBundle class]])
                        return bundle;
                }
            }
        }
    }
    return nil;
}

+ (NSBundle *)bundleForImageSearch
{
    NSArray *stack = [[[NSThread currentThread] threadDictionary]
        objectForKey:PearsResourceBundleStackKey];
    return [stack.lastObject isKindOfClass:[NSBundle class]] ?
        stack.lastObject : [self bundleForCurrentNib];
}

+ (void)pushBundleForImageSearch:(NSBundle *)bundle
{
    if (![bundle isKindOfClass:[NSBundle class]])
        return;
    NSMutableDictionary *threadDictionary =
        [[NSThread currentThread] threadDictionary];
    NSMutableArray *stack = [threadDictionary objectForKey:PearsResourceBundleStackKey];
    if (stack == nil) {
        stack = [[NSMutableArray alloc] init];
        [threadDictionary setObject:stack forKey:PearsResourceBundleStackKey];
    }
    [stack addObject:bundle];
}

+ (void)popBundleForImageSearch
{
    NSMutableDictionary *threadDictionary =
        [[NSThread currentThread] threadDictionary];
    NSMutableArray *stack = [threadDictionary objectForKey:PearsResourceBundleStackKey];
    if (stack.count > 0)
        [stack removeLastObject];
    if (stack.count == 0)
        [threadDictionary removeObjectForKey:PearsResourceBundleStackKey];
}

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
    return [self loadImageWithName:resource symbolCatalogName:resourceCatalogName
        symbolConfiguration:imageSymbolConfiguration
        isTemplateValue:imageIsTemplate variableValue:variableValue];
}

- (id)loadImageWithName:(NSString *)name symbolCatalogName:(NSString *)catalog
{
    return [self loadImageWithName:name symbolCatalogName:catalog
        symbolConfiguration:imageSymbolConfiguration
        isTemplateValue:imageIsTemplate variableValue:variableValue];
}

- (id)_loadImageWithName:(NSString *)name symbolCatalogName:(NSString *)catalog
       symbolConfiguration:(NSImageSymbolConfiguration *)configuration
          isTemplateValue:(NSNumber *)templateValue variableValue:(double)value
{
    return [self loadImageWithName:name symbolCatalogName:catalog
        symbolConfiguration:configuration isTemplateValue:templateValue
        variableValue:value];
}

- (id)loadImageWithName:(NSString *)name symbolCatalogName:(NSString *)catalog
       symbolConfiguration:(NSImageSymbolConfiguration *)configuration
          isTemplateValue:(NSNumber *)templateValue variableValue:(double)value
{
    NSString *resource = [name isKindOfClass:[NSString class]] && name.length > 0
        ? name : resourceName;
    if (![resource isKindOfClass:[NSString class]] || resource.length == 0)
        return nil;
    NSImage *image = nil;
    if (catalog.length > 0 || [resource hasPrefix:@"􀆪"]) {
        image = [NSImage imageWithSymbolName:resource bundle:[self.class bundleForImageSearch]
            variableValue:value accessibilityDescription:resource];
    }
    for (NSBundle *bundle in resource_search_bundles()) {
        if (image != nil)
            break;
        NSString *path = resource_path(bundle, resource);
        if (path != nil)
            image = [[NSImage alloc] initWithContentsOfFile:path];
    }
    if (image == nil)
        image = [NSImage imageNamed:resource];
    if (image != nil && [templateValue respondsToSelector:@selector(boolValue)])
        image.template = [templateValue boolValue];
    if (image != nil && configuration != nil)
        image = [image imageWithSymbolConfiguration:configuration];
    return image;
}
- (id)loadSoundWithName:(NSString *)name
{
    NSString *resource = [name isKindOfClass:[NSString class]] && name.length != 0
        ? name : resourceName;
    if (![resource isKindOfClass:[NSString class]] || resource.length == 0)
        return nil;
    for (NSBundle *bundle in resource_search_bundles()) {
        NSString *path = resource_path(bundle, resource);
        SEL selector = NSSelectorFromString(@"soundNamed:inBundle:");
        if (path != nil && [NSSound respondsToSelector:selector]) {
            id sound = ((id (*)(id, SEL, id, id))objc_msgSend)(
                [NSSound class], selector, resource, bundle);
            if (sound != nil)
                return sound;
        }
        if (path != nil) {
            SEL initSelector = NSSelectorFromString(@"initWithContentsOfFile:byReference:");
            if ([NSSound instancesRespondToSelector:initSelector]) {
                id allocated = [NSSound alloc];
                id sound = ((id (*)(id, SEL, id, BOOL))objc_msgSend)(
                    allocated, initSelector, path, NO);
                if (sound != nil)
                    return sound;
            }
        }
    }
    return [NSSound soundNamed:resource];
}

- (id)awakeAfterUsingCoder:(NSCoder *)coder
{
    (void)coder;
    if (resourceName.length == 0)
        return self;
    id image = [self loadImageWithName:resourceName];
    return image ?: self;
}
- (id)loadCIImageWithName:(NSString *)name
{
    NSString *resource = [name isKindOfClass:[NSString class]] && name.length != 0
        ? name : resourceName;
    if (![resource isKindOfClass:[NSString class]] || resource.length == 0)
        return nil;
    // TODO: Resolve catalog-qualified CIImage assets; CIImage's optional
    // dynamic lookup currently only handles ordinary bundle resource files.
    NSString *path = nil;
    for (NSBundle *bundle in resource_search_bundles()) {
        path = resource_path(bundle, resource);
        if (path != nil)
            break;
    }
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
