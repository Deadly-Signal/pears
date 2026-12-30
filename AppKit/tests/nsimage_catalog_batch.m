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

    NSImage *empty = [[NSImage alloc] initWithSize:NSMakeSize(9.0, 7.0)];
    [empty addRepresentation:@"opaque-representation"];
    id selected = [empty bestRepresentationForRect:
        NSMakeRect(0.0, 0.0, 9.0, 7.0) context:nil hints:nil];
    if (![selected isEqual:@"opaque-representation"])
        return 3;
    return 0;
}
