// SPDX-License-Identifier: MIT
#import <AppKit/NSColorGamut.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>
#import <stdint.h>
static char NSColorGamutKindKey;
static char NSColorGamutSpaceKey;
static NSColorGamut *NSColorGamutMake(int kind, CGColorSpaceRef space)
{
    NSColorGamut *g = [NSColorGamut new];
    objc_setAssociatedObject(g, &NSColorGamutKindKey, @(kind),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (space != NULL)
        objc_setAssociatedObject(g, &NSColorGamutSpaceKey,
                                 (__bridge id)space,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return g;
}
@implementation NSColorGamut
+ (instancetype)emptyGamut{return NSColorGamutMake(0, NULL);}
+ (instancetype)infiniteGamut{return NSColorGamutMake(2, NULL);}
+ (instancetype)gamutWithCGColorSpace:(CGColorSpaceRef)s{return s?NSColorGamutMake(1, s):nil;}
- (int)_kind{return [objc_getAssociatedObject(self,&NSColorGamutKindKey) intValue];}
- (CGColorSpaceRef)_space
{
    return (__bridge CGColorSpaceRef)objc_getAssociatedObject(self,
                                                               &NSColorGamutSpaceKey);
}
- (BOOL)isEmpty{return self._kind==0;}
- (BOOL)isInfinite{return self._kind==2;}
- (double)volume
{
    if (self.isEmpty) return 0.0;
    if (self.isInfinite) return INFINITY;
    size_t components = CGColorSpaceGetNumberOfComponents(self._space);
    if (components == 0) return 0.0;
    // TODO: Compute a geometric volume from profile boundary data once the
    // color-management backend exposes that data; unit volume is only a
    // normalized placeholder and is not a measured gamut volume.
    return 1.0;
}
- (BOOL)containsCGColor:(CGColorRef)c
{
    if (c == NULL || self.isEmpty) return NO;
    if (self.isInfinite) return YES;
    CGColorSpaceRef colorSpace = CGColorGetColorSpace(c);
    return colorSpace != NULL && self._space == colorSpace;
}
- (BOOL)containsGamut:(NSColorGamut *)g
{
    if (!g) return NO;
    if (self.isInfinite || g.isEmpty) return YES;
    if (self.isEmpty || g.isInfinite) return NO;
    return self._space == g._space;
}
- (BOOL)intersectsGamut:(NSColorGamut *)g
{
    if (!g || self.isEmpty || g.isEmpty) return NO;
    if (self.isInfinite || g.isInfinite) return YES;
    // Without profile boundary data, only identical spaces are proven to
    // intersect; claiming overlap for distinct spaces would be unsafe.
    return self._space == g._space;
}
- (NSColorGamut *)unionWithGamut:(NSColorGamut *)g{return !g?nil:(self.isInfinite||g.isInfinite?[NSColorGamut infiniteGamut]:([self isEmpty]?g:([g isEmpty]?self:self)));}
- (NSColorGamut *)intersectionWithGamut:(NSColorGamut *)g{return !g?nil:([self isEmpty]||g.isEmpty?[NSColorGamut emptyGamut]:([self isInfinite]?g:([g isInfinite]?self:([self isEqual:g]?self:[NSColorGamut emptyGamut]))));}
- (BOOL)isEqualToGamut:(NSColorGamut *)g
{
    if (!g || self._kind != g._kind) return NO;
    return self._kind != 1 ||
        self._space == g._space;
}
- (BOOL)isEqual:(id)o{return [o isKindOfClass:[NSColorGamut class]]&&[self isEqualToGamut:o];}
- (NSUInteger)hash
{
    if (self._kind != 1) return (NSUInteger)self._kind;
    return (NSUInteger)(uintptr_t)self._space;
}
- (id)copyWithZone:(NSZone *)z{(void)z;return self;}
@end
