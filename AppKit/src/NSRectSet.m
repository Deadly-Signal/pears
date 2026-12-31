// SPDX-License-Identifier: MIT
#import <AppKit/NSRectSet.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
static char PearsRectSetKey;
static NSMutableArray<NSValue *> *PearsRects(NSRectSet *set) {
    NSMutableArray *a=objc_getAssociatedObject(set,&PearsRectSetKey);
    if (!a) { a=[NSMutableArray array]; objc_setAssociatedObject(set,&PearsRectSetKey,a,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return a;
}
@implementation NSRectSet
+ (BOOL)supportsSecureCoding { return YES; }
- (void)addRect:(NSRect)rect { if (!NSIsEmptyRect(rect)) [PearsRects(self) addObject:[NSValue valueWithRect:rect]]; }
- (void)removeRect:(NSRect)rect {
    // TODO: Subtract intersections into up to four remainder rectangles.
    NSMutableArray *a=PearsRects(self);
    NSIndexSet *i=[a indexesOfObjectsPassingTest:^BOOL(NSValue *v,NSUInteger n,BOOL *stop){(void)n;(void)stop;return NSIntersectsRect(v.rectValue,rect);}];
    [a removeObjectsAtIndexes:i];
}
- (NSArray<NSValue *> *)rects { return [PearsRects(self) copy]; }
- (NSRect)bounds {
    NSArray *a=PearsRects(self); if (!a.count) return NSZeroRect;
    NSRect r=[a[0] rectValue]; for (NSUInteger i=1;i<a.count;i++) r=NSUnionRect(r,[a[i] rectValue]); return r;
}
- (BOOL)containsPoint:(NSPoint)point { for (NSValue *v in PearsRects(self)) if (NSPointInRect(point,v.rectValue)) return YES; return NO; }
- (BOOL)intersectsRect:(NSRect)rect { for (NSValue *v in PearsRects(self)) if (NSIntersectsRect(rect,v.rectValue)) return YES; return NO; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; NSRectSet *copy=[NSRectSet new]; for (NSValue *v in PearsRects(self)) [copy addRect:v.rectValue]; return copy; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeObject:self.rects forKey:@"rects"]; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self=[super init])) for (NSValue *v in [coder decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class],[NSValue class],nil] forKey:@"rects"]) [self addRect:v.rectValue]; return self; }
@end
