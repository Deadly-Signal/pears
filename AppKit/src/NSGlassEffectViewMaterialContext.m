// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassEffectViewMaterialContext.h>
#import <objc/runtime.h>
static char PearsGlassContextStyleKey;
static char PearsGlassContextMaterialKey;
@implementation _NSGlassEffectViewMaterialContext
- (instancetype)init { return [self initWithMaterial:nil style:nil]; }
- (instancetype)initWithMaterial:(id)material style:(id)style
{
    self = [super init];
    if (self) { self.material = material; self.style = style; }
    return self;
}
- (id)style { return objc_getAssociatedObject(self, &PearsGlassContextStyleKey); }
- (void)setStyle:(id)value { objc_setAssociatedObject(self, &PearsGlassContextStyleKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)material { return objc_getAssociatedObject(self, &PearsGlassContextMaterialKey); }
- (void)setMaterial:(id)value { objc_setAssociatedObject(self, &PearsGlassContextMaterialKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[[self class] alloc] initWithMaterial:self.material style:self.style];
}
@end
