// SPDX-License-Identifier: MIT
#import <AppKit/NSColorGamut.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char NSColorGamutKindKey;
static NSColorGamut *NSColorGamutMake(int kind){NSColorGamut *g=[NSColorGamut new];objc_setAssociatedObject(g,&NSColorGamutKindKey,@(kind),OBJC_ASSOCIATION_RETAIN_NONATOMIC);return g;}
@implementation NSColorGamut
+ (instancetype)emptyGamut{return NSColorGamutMake(0);}
+ (instancetype)infiniteGamut{return NSColorGamutMake(2);}
+ (instancetype)gamutWithCGColorSpace:(CGColorSpaceRef)s{return s?NSColorGamutMake(1):nil;}
- (int)_kind{return [objc_getAssociatedObject(self,&NSColorGamutKindKey) intValue];}
- (BOOL)isEmpty{return self._kind==0;}
- (BOOL)isInfinite{return self._kind==2;}
// TODO: Derive finite gamut containment and volume from the color-space profile.
- (double)volume{return self.isEmpty?0.0:(self.isInfinite?INFINITY:1.0);}
- (BOOL)containsCGColor:(CGColorRef)c{return c!=NULL&&(self.isInfinite||!self.isEmpty);}
- (BOOL)containsGamut:(NSColorGamut *)g{return g&&(self.isInfinite||[self isEqual:g]||g.isEmpty);}
- (BOOL)intersectsGamut:(NSColorGamut *)g{return g&&!self.isEmpty&&!g.isEmpty;}
- (NSColorGamut *)unionWithGamut:(NSColorGamut *)g{return !g?nil:(self.isInfinite||g.isInfinite?[NSColorGamut infiniteGamut]:([self isEmpty]?g:([g isEmpty]?self:self)));}
- (NSColorGamut *)intersectionWithGamut:(NSColorGamut *)g{return !g?nil:([self isEmpty]||g.isEmpty?[NSColorGamut emptyGamut]:([self isInfinite]?g:([g isInfinite]?self:([self isEqual:g]?self:[NSColorGamut emptyGamut]))));}
- (BOOL)isEqualToGamut:(NSColorGamut *)g{return g&&self._kind==g._kind;}
- (BOOL)isEqual:(id)o{return [o isKindOfClass:[NSColorGamut class]]&&[self isEqualToGamut:o];}
- (NSUInteger)hash{return (NSUInteger)self._kind;}
- (id)copyWithZone:(NSZone *)z{(void)z;return self;}
@end
