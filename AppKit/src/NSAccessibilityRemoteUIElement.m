// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#import <stdatomic.h>

static _Atomic(signed char) PearsRemoteUIApp;
static _Atomic(int) PearsRemoteProcessIdentifier;
static char PearsRemoteTokenElementKey;
static char PearsRemoteTokenProcessKey;

@implementation NSAccessibilityRemoteUIElement
@synthesize windowUIElement = _windowUIElement, topLevelUIElement = _topLevelUIElement;
@synthesize presenterView = _presenterView;
+ (void)setRemoteUIApp:(signed char)value { atomic_store(&PearsRemoteUIApp, value != 0); }
+ (signed char)isRemoteUIApp { return atomic_load(&PearsRemoteUIApp); }
+ (void)registerRemoteUIProcessIdentifier:(int)identifier
{
    atomic_store(&PearsRemoteProcessIdentifier, identifier > 0 ? identifier : 0);
}
+ (void)unregisterRemoteUIProcessIdentifier:(int)identifier
{
    int expected = identifier;
    if (identifier > 0)
        (void)atomic_compare_exchange_strong(&PearsRemoteProcessIdentifier,
                                             &expected, 0);
}
+ (id)remoteTokenForLocalUIElement:(id)element
{
    if (element == nil) return nil;
    // TODO: Replace this local-only token when pearOS exports process-safe AX tokens.
    id token = [NSObject new];
    objc_setAssociatedObject(token, &PearsRemoteTokenElementKey, element,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(token, &PearsRemoteTokenProcessKey,
                             @(atomic_load(&PearsRemoteProcessIdentifier)),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return token;
}
- (instancetype)initWithAXUIElement:(void *)element
{
    if ((self = [super init])) _elementRef = element;
    return self;
}
- (instancetype)initWithRemoteToken:(id)token
{
    if ((self = [super init])) {
        _windowUIElement = objc_getAssociatedObject(token, &PearsRemoteTokenElementKey);
        NSNumber *pid = objc_getAssociatedObject(token, &PearsRemoteTokenProcessKey);
        if (pid != nil)
            objc_setAssociatedObject(self, &PearsRemoteTokenProcessKey, pid,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (void *)AXUIElement { return _elementRef; }
- (int)processIdentifier
{
    NSNumber *identifier = objc_getAssociatedObject(
        self, &PearsRemoteTokenProcessKey);
    if (identifier != nil)
        return identifier.intValue;
    return atomic_load(&PearsRemoteProcessIdentifier);
}
- (NSArray *)accessibilityAttributeNames
{
    id object = self.windowUIElement;
    return [object respondsToSelector:@selector(accessibilityAttributeNames)]
        ? [object accessibilityAttributeNames] : @[];
}
- (id)accessibilityAttributeValue:(NSString *)attribute
{
    id object = self.windowUIElement;
    return [object respondsToSelector:@selector(accessibilityAttributeValue:)]
        ? [object accessibilityAttributeValue:attribute] : nil;
}
- (id)accessibilityFocusedUIElement
{
    return [self accessibilityAttributeValue:@"AXFocusedUIElement"];
}
- (id)accessibilityHitTest:(NSPoint)point
{
    id object = self.windowUIElement;
    SEL selector = @selector(accessibilityHitTest:);
    if (![object respondsToSelector:selector]) return nil;
    id (*hitTest)(id, SEL, NSPoint) = (id (*)(id, SEL, NSPoint))[object methodForSelector:selector];
    return hitTest(object, selector, point);
}
- (signed char)accessibilityIsIgnored { return self.windowUIElement == nil; }
- (signed char)accessibilityIsAttributeSettable:(NSString *)attribute
{
    id object = self.windowUIElement;
    SEL selector = @selector(accessibilityIsAttributeSettable:);
    if (![object respondsToSelector:selector]) return 0;
    signed char (*isSettable)(id, SEL, id) =
        (signed char (*)(id, SEL, id))[object methodForSelector:selector];
    return isSettable(object, selector, attribute);
}
@end
