// SPDX-License-Identifier: MIT
#import <AppKit/NSCatalogColor.h>
#import <AppKit/NSColorList.h>
#import <objc/runtime.h>
@interface NSCatalogColor ()
- (NSColor *)_base;
@end
@implementation NSCatalogColor
- (instancetype)initWithCatalogName:(id)n colorName:(id)c genericColor:(NSColor *)color
{
    if (![n isKindOfClass:[NSString class]] || ![c isKindOfClass:[NSString class]] || color == nil) return nil;
    self=[super init]; if(self){catalogNameComponent=[n copy];colorNameComponent=[c copy];genericColor=color;} return self;
}
- (NSString *)catalogNameComponent{return catalogNameComponent;}
- (NSString *)colorNameComponent{return colorNameComponent;}
- (NSColor *)_base
{
    NSColor *resolved = genericColor;
    if (resolved == nil && catalogNameComponent != nil && colorNameComponent != nil)
        resolved = [[NSColorList colorListNamed:catalogNameComponent]
            colorWithKey:colorNameComponent];
    // Unavailable catalogs/keys must not make the NSColor scalar accessors
    // message nil and silently report black with an unrelated color space.
    return resolved ?: [NSColor clearColor];
}
- (double)redComponent{return self._base.redComponent;}
- (double)greenComponent{return self._base.greenComponent;}
- (double)blueComponent{return self._base.blueComponent;}
- (double)alphaComponent{return self._base.alphaComponent;}
- (NSColorSpace *)colorSpace{return self._base.colorSpace;}
- (void)set{[self._base set];}
- (void)setFill{[self._base setFill];}
- (void)setStroke{[self._base setStroke];}
@end
@implementation NSDynamicNamedColor
- (NSColor *)resolvedColor { return [self _base]; }
- (double)redComponent{return self.resolvedColor.redComponent;}
- (double)greenComponent{return self.resolvedColor.greenComponent;}
- (double)blueComponent{return self.resolvedColor.blueComponent;}
- (double)alphaComponent{return self.resolvedColor.alphaComponent;}
- (void)set{[self.resolvedColor set];}
- (void)setFill{[self.resolvedColor setFill];}
- (void)setStroke{[self.resolvedColor setStroke];}
@end
