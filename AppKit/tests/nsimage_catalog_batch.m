// SPDX-License-Identifier: MIT
// Exercise NSImage catalog/symbol fallback, representation choice, and coding.
#import <AppKit/NSImage.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>

@interface PearsImageCatalogTestImage : NSImage
+ (instancetype)_catalogImageWithName:(NSString *)name bundle:(NSBundle *)bundle;
@end

@implementation PearsImageCatalogTestImage
+ (instancetype)_catalogImageWithName:(NSString *)name bundle:(NSBundle *)bundle
{
    (void)bundle;
    return [name isEqualToString:@"catalog-fixture"] ?
        [[self alloc] initWithSize:NSMakeSize(18.0, 12.0)] : nil;
}
@end

int main(void)
{
    NSImage *catalogImage = [PearsImageCatalogTestImage
        imageNamed:@"catalog-fixture"];
    if (catalogImage == nil || catalogImage.size.width != 18.0)
        return 1;
    if ([PearsImageCatalogTestImage imageNamed:@"catalog-fixture"] !=
        catalogImage)
        return 2;
    [PearsImageCatalogTestImage registerImage:catalogImage
        forName:@"class-cache-fixture"];
    NSImage *baseClassImage = [[NSImage alloc]
        initWithSize:NSMakeSize(3.0, 3.0)];
    [NSImage registerImage:baseClassImage forName:@"class-cache-fixture"];
    if ([PearsImageCatalogTestImage imageNamed:@"class-cache-fixture"] !=
            catalogImage ||
        [NSImage imageNamed:@"class-cache-fixture"] != baseClassImage)
        return 6;
    [PearsImageCatalogTestImage unregisterImageForName:@"class-cache-fixture"];
    [NSImage unregisterImageForName:@"class-cache-fixture"];

    NSImage *empty = [[NSImage alloc] initWithSize:NSMakeSize(9.0, 7.0)];
    [empty addRepresentation:@"opaque-representation"];
    id selected = [empty bestRepresentationForRect:
        NSMakeRect(0.0, 0.0, 9.0, 7.0) context:nil hints:nil];
    if (![selected isEqual:@"opaque-representation"])
        return 3;
    NSImage *registered = [[NSImage alloc]
        initWithSize:NSMakeSize(4.0, 4.0)];
    [NSImage registerImage:registered forName:@"cache-invalidation-fixture"];
    if ([NSImage imageNamed:@"cache-invalidation-fixture"] != registered)
        return 4;
    [registered setName:@"renamed-cache-invalidation-fixture"];
    if ([NSImage imageNamed:@"cache-invalidation-fixture"] == registered)
        return 5;
    [NSImage unregisterImageForName:@"cache-invalidation-fixture"];
    [NSImage unregisterImageForName:@"renamed-cache-invalidation-fixture"];
    return 0;
}
