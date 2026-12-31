// SPDX-License-Identifier: MIT
#import <AppKit/NSCalibratedRGBColor.h>
#import <objc/runtime.h>
#import <math.h>

static double NSCalibratedClamp(double v) { return isnan(v) || v < 0 ? 0 : (v > 1 ? 1 : v); }
@implementation NSCalibratedRGBColor
- (instancetype)initWithRed:(double)r green:(double)g blue:(double)b alpha:(double)a
{
    self = [super init];
    if (self) { redComponent=NSCalibratedClamp(r); greenComponent=NSCalibratedClamp(g); blueComponent=NSCalibratedClamp(b); alphaComponent=NSCalibratedClamp(a); _cachedCGColor=NULL; }
    return self;
}
- (double)redComponent { return redComponent; }
- (double)greenComponent { return greenComponent; }
- (double)blueComponent { return blueComponent; }
- (double)alphaComponent { return alphaComponent; }
- (long)numberOfComponents { return 4; }
- (void)getComponents:(double *)v { if(v){v[0]=redComponent;v[1]=greenComponent;v[2]=blueComponent;v[3]=alphaComponent;} }
- (void)getRed:(double *)r green:(double *)g blue:(double *)b alpha:(double *)a { if(r)*r=redComponent;if(g)*g=greenComponent;if(b)*b=blueComponent;if(a)*a=alphaComponent; }
@end
@implementation NSCachedRGBColor
@end
