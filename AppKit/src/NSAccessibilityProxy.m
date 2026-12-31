// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
#import <objc/runtime.h>
static char PearsAccessibilityProxyElementKey;
@implementation NSAccessibilityProxy
- (instancetype)initWithRealElement:(id)element
{
    if ((self = [super init]))
        objc_setAssociatedObject(self, &PearsAccessibilityProxyElementKey, element,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return self;
}
- (id)realElement { return objc_getAssociatedObject(self, &PearsAccessibilityProxyElementKey); }
- (id)accessibilityAttributeValue:(NSString *)attribute
{
    id element = self.realElement;
    SEL selector = @selector(accessibilityAttributeValue:);
    return [element respondsToSelector:selector] ? [element accessibilityAttributeValue:attribute] : nil;
}
- (void)accessibilitySetValue:(id)value forAttribute:(NSString *)attribute
{
    id element = self.realElement;
    SEL selector = @selector(accessibilitySetValue:forAttribute:);
    if ([element respondsToSelector:selector]) [element accessibilitySetValue:value forAttribute:attribute];
}
- (NSArray *)accessibilityAttributeNames
{
    id element = self.realElement;
    return [element respondsToSelector:@selector(accessibilityAttributeNames)]
        ? [element accessibilityAttributeNames] : @[];
}
- (NSArray *)accessibilityActionNames
{
    id element = self.realElement;
    return [element respondsToSelector:@selector(accessibilityActionNames)]
        ? [element accessibilityActionNames] : @[];
}
- (void)accessibilityPerformAction:(NSString *)action
{
    id element = self.realElement;
    if ([element respondsToSelector:@selector(accessibilityPerformAction:)])
        [element accessibilityPerformAction:action];
}
- (signed char)accessibilityIsIgnored
{
    id element = self.realElement;
    return [element respondsToSelector:@selector(accessibilityIsIgnored)]
        ? [element accessibilityIsIgnored] : 1;
}
- (id)accessibilityHitTest:(NSPoint)point
{
    id element = self.realElement;
    return [element respondsToSelector:@selector(accessibilityHitTest:)]
        ? [element accessibilityHitTest:point] : nil;
}
- (id)accessibilityFocusedUIElement
{
    id element = self.realElement;
    return [element respondsToSelector:@selector(accessibilityFocusedUIElement)]
        ? [element accessibilityFocusedUIElement] : nil;
}
- (signed char)accessibilityIsAttributeSettable:(NSString *)attribute
{
    id element = self.realElement;
    return [element respondsToSelector:@selector(accessibilityIsAttributeSettable:)]
        ? [element accessibilityIsAttributeSettable:attribute] : 0;
}
- (NSUInteger)hash { return self.realElement == nil ? 0 : [self.realElement hash]; }
- (signed char)isEqual:(id)object
{
    if (object == self) return 1;
    id other = [object respondsToSelector:@selector(realElement)] ? [object realElement] : object;
    id element = self.realElement;
    return element == other || (element != nil && [element isEqual:other]);
}
@end
