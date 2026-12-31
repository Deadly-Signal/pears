// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollPocket.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsPocketElementsKey, PearsPocketContainersKey, PearsPocketEdgeKey;
static char PearsPocketStyleKey, PearsPocketAppearanceKey, PearsPocketSolidKey;
static char PearsPocketSeparatorsKey, PearsPocketColorKey, PearsPocketAdaptivityKey;

@implementation NSScrollPocket
- (void)setEdge:(long long)value { objc_setAssociatedObject(self, &PearsPocketEdgeKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (long long)edge { return [objc_getAssociatedObject(self, &PearsPocketEdgeKey) longLongValue]; }
- (void)setStyle:(long long)value { objc_setAssociatedObject(self, &PearsPocketStyleKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self setNeedsLayout:YES]; }
- (long long)style { return [objc_getAssociatedObject(self, &PearsPocketStyleKey) longLongValue]; }
- (void)setAppearanceBias:(NSAppearance *)value { objc_setAssociatedObject(self, &PearsPocketAppearanceKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSAppearance *)appearanceBias { return objc_getAssociatedObject(self, &PearsPocketAppearanceKey); }
- (void)setPrefersSolidColorHardPocket:(signed char)value { objc_setAssociatedObject(self, &PearsPocketSolidKey, @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (signed char)prefersSolidColorHardPocket { return [objc_getAssociatedObject(self, &PearsPocketSolidKey) boolValue]; }
- (void)set_showSeparatorsOnHardPocket:(signed char)value { objc_setAssociatedObject(self, &PearsPocketSeparatorsKey, @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (signed char)_showSeparatorsOnHardPocket { return [objc_getAssociatedObject(self, &PearsPocketSeparatorsKey) boolValue]; }
- (NSView *)captureView { return [self _elementsForKey:&PearsPocketElementsKey].firstObject; }
- (void)setCaptureColor:(NSColor *)value { objc_setAssociatedObject(self, &PearsPocketColorKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSColor *)captureColor { return objc_getAssociatedObject(self, &PearsPocketColorKey); }
- (void)setAllowsColorSchemeAdaptivity:(signed char)value { objc_setAssociatedObject(self, &PearsPocketAdaptivityKey, @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (signed char)allowsColorSchemeAdaptivity { return [objc_getAssociatedObject(self, &PearsPocketAdaptivityKey) boolValue]; }
- (NSMutableArray *)_elementsForKey:(char *)key
{
    NSMutableArray *array = objc_getAssociatedObject(self, key);
    if (array == nil) {
        array = [NSMutableArray array];
        objc_setAssociatedObject(self, key, array, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return array;
}
- (void)addElement:(NSView *)element { [self addElement:element ofStyle:self.style]; }
- (void)addElement:(NSView *)element ofStyle:(long long)style
{
    (void)style;
    if (element == nil) return;
    [[self _elementsForKey:&PearsPocketElementsKey] addObject:element];
    if (element.superview != self) [self addSubview:element];
    [self setNeedsLayout:YES];
}
- (void)removeElement:(NSView *)element
{
    [[self _elementsForKey:&PearsPocketElementsKey] removeObject:element];
    if (element.superview == self) [element removeFromSuperview];
}
- (void)addElementContainer:(NSView *)container
{
    if (container == nil) return;
    [[self _elementsForKey:&PearsPocketContainersKey] addObject:container];
    if (container.superview != self) [self addSubview:container];
}
- (void)removeElementContainer:(NSView *)container
{
    [[self _elementsForKey:&PearsPocketContainersKey] removeObject:container];
    if (container.superview == self) [container removeFromSuperview];
}
- (void)setState:(struct NSScrollPocketState)state animated:(BOOL)animated
{
    if (isfinite(state.x2))
        self.alphaValue = fmax(0.0, fmin(state.x2, 1.0));
    (void)animated;
}
- (void)layout
{
    [super layout];
    for (NSView *view in [self _elementsForKey:&PearsPocketElementsKey])
        [view setFrame:self.bounds];
}
@end
