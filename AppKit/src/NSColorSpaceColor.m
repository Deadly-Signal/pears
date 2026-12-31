// SPDX-License-Identifier: MIT
#import <AppKit/NSColorSpaceColor.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>
static char NSColorSpaceColorValuesKey;
@implementation NSColorSpaceColor
- (instancetype)initWithColorSpace:(NSColorSpace *)space components:(const double *)values count:(long long)count
{
    if(!space || !values || count != space.numberOfColorComponents+1 ||
       count<1 || count>16) return nil;
    for (long long i = 0; i < count; i++)
        if (!isfinite(values[i])) return nil;
    self=[super init]; if(self){colorSpace=space;numComponents=count;_headroom=1.0;NSMutableArray *a=[NSMutableArray arrayWithCapacity:(NSUInteger)count];for(long long i=0;i<count;i++)[a addObject:@(values[i])];objc_setAssociatedObject(self,&NSColorSpaceColorValuesKey,a,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}return self;
}
- (NSColorSpace *)colorSpace{return colorSpace;}
- (NSInteger)numberOfComponents{return (NSInteger)numComponents;}
- (void)getComponents:(double *)out{NSArray *a=objc_getAssociatedObject(self,&NSColorSpaceColorValuesKey);if(out)for(long long i=0;i<numComponents;i++)out[i]=[a[(NSUInteger)i] doubleValue];}
- (double)alphaComponent{NSArray *a=objc_getAssociatedObject(self,&NSColorSpaceColorValuesKey);return [a.lastObject doubleValue];}
- (double)redComponent{double v[16]={0};[self getComponents:v];return v[0];}
- (double)greenComponent{double v[16]={0};[self getComponents:v];return numComponents>2?v[1]:v[0];}
- (double)blueComponent{double v[16]={0};[self getComponents:v];return numComponents>3?v[2]:v[0];}
- (double)contentHeadroom{return _headroom;}
- (instancetype)colorByApplyingContentHeadroom:(double)h
{
    if(!isfinite(h)||h<0)return nil;
    NSColorSpaceColor *copy=[[[self class] alloc] init];
    if(copy){copy->colorSpace=colorSpace;copy->numComponents=numComponents;copy->_headroom=h;
        double values[16];[self getComponents:values];
        NSMutableArray *a=[NSMutableArray arrayWithCapacity:(NSUInteger)numComponents];
        // Keep alpha unchanged; scale color channels in extended-range
        // spaces so the requested headroom changes the represented color.
        for(long long i=0;i<numComponents;i++)
            [a addObject:@(i + 1 < numComponents ? values[i] * h : values[i])];
        objc_setAssociatedObject(copy,&NSColorSpaceColorValuesKey,a,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
    return copy;
}
@end
