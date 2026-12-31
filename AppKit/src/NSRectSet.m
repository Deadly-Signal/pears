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
    if (NSIsEmptyRect(rect)) return;
    NSMutableArray<NSValue *> *rects = PearsRects(self);
    NSMutableArray<NSValue *> *remaining = [NSMutableArray arrayWithCapacity:rects.count];
    for (NSValue *value in rects) {
        NSRect source = value.rectValue;
        if (!NSIntersectsRect(source, rect)) {
            [remaining addObject:value];
            continue;
        }
        NSRect intersection = NSIntersectionRect(source, rect);
        NSRect pieces[] = {
            NSMakeRect(NSMinX(source), NSMinY(source), NSWidth(source),
                       NSMinY(intersection) - NSMinY(source)),
            NSMakeRect(NSMinX(source), NSMaxY(intersection), NSWidth(source),
                       NSMaxY(source) - NSMaxY(intersection)),
            NSMakeRect(NSMinX(source), NSMinY(intersection),
                       NSMinX(intersection) - NSMinX(source), NSHeight(intersection)),
            NSMakeRect(NSMaxX(intersection), NSMinY(intersection),
                       NSMaxX(source) - NSMaxX(intersection), NSHeight(intersection))
        };
        for (NSUInteger index = 0; index < sizeof(pieces) / sizeof(pieces[0]); index++) {
            if (!NSIsEmptyRect(pieces[index]))
                [remaining addObject:[NSValue valueWithRect:pieces[index]]];
        }
    }
    [rects setArray:remaining];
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
