// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityElement.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSHashTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#import <AppKit/NSAccessibility.h>
#import <dispatch/dispatch.h>
#import <dlfcn.h>

// Tahoe's NSAccessibilityElement has no instance ivars; associated values keep
// this selected API slice from changing its eight-byte instance layout.
static char PearsAccessibilityRoleKey;
static char PearsAccessibilityFrameKey;
static char PearsAccessibilityFrameInParentSpaceKey;
static char PearsAccessibilityElementKey;
static char PearsAccessibilityFocusedKey;
static char PearsAccessibilitySelectedKey;
static char PearsAccessibilityActivationPointKey;
static char PearsAccessibilityLabelKey;
static char PearsAccessibilityTitleKey;
static char PearsAccessibilityChildrenKey;
static char PearsAccessibilityNavigationChildrenKey;
static char PearsAccessibilityHelpKey;
static char PearsAccessibilityRoleDescriptionKey;
static char PearsAccessibilityValueKey;
static char PearsAccessibilityActionHandlerKey;
static char PearsAccessibilityFocusedElementKey;
static id PearsAccessibilityParent(id element);
static NSMapTable *PearsAccessibilityParents;

static NSRect PearsAccessibilityFrameInScreen(id element, NSHashTable *visited)
{
    NSRect frame = [element accessibilityFrame];
    if ([visited containsObject:element])
        return frame;
    [visited addObject:element];
    id parent = PearsAccessibilityParent(element);
    NSValue *parentFrameValue = objc_getAssociatedObject(
        element, &PearsAccessibilityFrameInParentSpaceKey);
    if (parent != nil && parentFrameValue != nil &&
        [parent respondsToSelector:@selector(accessibilityFrame)]) {
        NSRect parentFrame = PearsAccessibilityFrameInScreen(parent, visited);
        NSRect parentSpaceFrame = NSZeroRect;
        [parentFrameValue getValue:&parentSpaceFrame];
        frame.origin.x = parentFrame.origin.x + parentSpaceFrame.origin.x;
        frame.origin.y = parentFrame.origin.y + parentSpaceFrame.origin.y;
        frame.size = parentSpaceFrame.size;
    }
    return frame;
}

static NSRect PearsAccessibilityResolvedFrameInScreen(id element)
{
    NSHashTable *visited = [NSHashTable hashTableWithOptions:
        NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPointerPersonality];
    return PearsAccessibilityFrameInScreen(element, visited);
}

@interface NSAccessibilityElement (PearsAccessibilityTraversal)
- (id)_pearsAccessibilityHitTest:(NSPoint)point visited:(NSHashTable *)visited;
@end

static signed char PearsAccessibilityDispatchAction(id element,
                                                     NSString *action)
{
    signed char (^handler)(NSString *) =
        objc_getAssociatedObject(element, &PearsAccessibilityActionHandlerKey);
    if (handler != nil && handler(action) != 0)
        return 1;

    NSAccessibilityActionHandler bridgeHandler = objc_getAssociatedObject(
        [NSString class], &PearsAccessibilityActionHandlerKey);
    if (bridgeHandler != nil && bridgeHandler(element, action) != 0)
        return 1;

    SEL selector = NSSelectorFromString(action);
    id parent = PearsAccessibilityParent(element);
    if (parent != nil && [parent respondsToSelector:selector]) {
        IMP implementation = [parent methodForSelector:selector];
        Method baseMethod = class_getInstanceMethod(
            [NSAccessibilityElement class], selector);
        if ([parent isKindOfClass:[NSAccessibilityElement class]] &&
            baseMethod != NULL &&
            implementation == method_getImplementation(baseMethod))
            return 0;
        return ((signed char (*)(id, SEL))implementation)(parent, selector) != 0;
    }
    typedef signed char (*PearsAccessibilityActionTransport)(id, NSString *);
    static PearsAccessibilityActionTransport transport;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        transport = (PearsAccessibilityActionTransport)dlsym(
            RTLD_DEFAULT, "_NSAccessibilityPerformAction");
        if (transport == NULL)
            transport = (PearsAccessibilityActionTransport)dlsym(
                RTLD_DEFAULT, "NSAccessibilityPerformAction");
        if (transport == NULL)
            transport = (PearsAccessibilityActionTransport)dlsym(
                RTLD_DEFAULT, "PearsAccessibilityServicePerformAction");
    });
    if (transport != NULL)
        return transport(element, action) != 0;
    // TODO: Forward actions via pearOS accessibility IPC when its action API is exported.
    return 0;
}

static id PearsAccessibilityParent(id element)
{
    @synchronized ([NSAccessibilityElement class]) {
        if (PearsAccessibilityParents == nil)
            PearsAccessibilityParents = [NSMapTable weakToWeakObjectsMapTable];
        return [PearsAccessibilityParents objectForKey:element];
    }
}

static void PearsSetAccessibilityParent(id element, id parent)
{
    @synchronized ([NSAccessibilityElement class]) {
        if (PearsAccessibilityParents == nil)
            PearsAccessibilityParents = [NSMapTable weakToWeakObjectsMapTable];
        if (parent == nil)
            [PearsAccessibilityParents removeObjectForKey:element];
        else
            [PearsAccessibilityParents setObject:parent forKey:element];
    }
}

@implementation NSAccessibilityElement

+ (instancetype)accessibilityElementWithRole:(NSAccessibilityRole)role
                                       frame:(NSRect)frame
                                       label:(NSString *)label
                                      parent:(id)parent
{
    NSAccessibilityElement *element = [[self alloc] init];
    element.accessibilityRole = role;
    element.accessibilityFrame = frame;
    element.accessibilityLabel = label;
    element.accessibilityParent = parent;
    return element;
}

- (NSAccessibilityRole)accessibilityRole
{
    return objc_getAssociatedObject(self, &PearsAccessibilityRoleKey);
}

- (void)setAccessibilityRole:(NSAccessibilityRole)role
{
    objc_setAssociatedObject(self, &PearsAccessibilityRoleKey, role,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (NSRect)accessibilityFrame
{
    NSRect frame = NSZeroRect;
    NSValue *value = objc_getAssociatedObject(self, &PearsAccessibilityFrameKey);
    if (value != nil)
        [value getValue:&frame];
    return frame;
}

- (void)setAccessibilityFrame:(NSRect)frame
{
    NSValue *value = [NSValue valueWithBytes:&frame objCType:@encode(NSRect)];
    objc_setAssociatedObject(self, &PearsAccessibilityFrameKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSRect)accessibilityFrameInParentSpace
{
    NSRect frame = self.accessibilityFrame;
    NSValue *value = objc_getAssociatedObject(
        self, &PearsAccessibilityFrameInParentSpaceKey);
    if (value != nil)
        [value getValue:&frame];
    return frame;
}

- (void)setAccessibilityFrameInParentSpace:(NSRect)frame
{
    NSValue *value = [NSValue valueWithBytes:&frame objCType:@encode(NSRect)];
    objc_setAssociatedObject(self, &PearsAccessibilityFrameInParentSpaceKey,
                             value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (signed char)isAccessibilityElement
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsAccessibilityElementKey);
    return value == nil ? 1 : (signed char)value.boolValue;
}

- (void)setAccessibilityElement:(signed char)element
{
    objc_setAssociatedObject(self, &PearsAccessibilityElementKey,
                             @(element != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (signed char)isAccessibilityFocused
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsAccessibilityFocusedKey);
    return value == nil ? 0 : (signed char)value.boolValue;
}

- (void)setAccessibilityFocused:(signed char)focused
{
    signed char changed = self.isAccessibilityFocused != (focused != 0);
    @synchronized ([NSAccessibilityElement class]) {
        id current = objc_getAssociatedObject([NSAccessibilityElement class],
                                               &PearsAccessibilityFocusedElementKey);
        if (focused != 0) {
            if (current != nil && current != self)
                objc_setAssociatedObject(current, &PearsAccessibilityFocusedKey,
                                         @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject([NSAccessibilityElement class],
                                     &PearsAccessibilityFocusedElementKey, self,
                                     OBJC_ASSOCIATION_ASSIGN);
        } else if (current == self) {
            objc_setAssociatedObject([NSAccessibilityElement class],
                                     &PearsAccessibilityFocusedElementKey, nil,
                                     OBJC_ASSOCIATION_ASSIGN);
        }
    }
    objc_setAssociatedObject(self, &PearsAccessibilityFocusedKey,
                             @(focused != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (changed)
        NSAccessibilityPostNotification(
            self, NSAccessibilityFocusedUIElementChangedNotification);
}

- (signed char)isAccessibilitySelected
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsAccessibilitySelectedKey);
    return value == nil ? 0 : (signed char)value.boolValue;
}

- (void)setAccessibilitySelected:(signed char)selected
{
    signed char changed = self.isAccessibilitySelected != (selected != 0);
    objc_setAssociatedObject(self, &PearsAccessibilitySelectedKey,
                             @(selected != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (changed)
        NSAccessibilityPostNotification(
            self.accessibilityParent ?: self,
            NSAccessibilitySelectedChildrenChangedNotification);
}

- (signed char (^)(NSString *))accessibilityActionHandler
{
    return objc_getAssociatedObject(self, &PearsAccessibilityActionHandlerKey);
}

- (void)setAccessibilityActionHandler:(signed char (^)(NSString *))handler
{
    objc_setAssociatedObject(self, &PearsAccessibilityActionHandlerKey, handler,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (NSPoint)accessibilityActivationPoint
{
    NSValue *value = objc_getAssociatedObject(
        self, &PearsAccessibilityActivationPointKey);
    if (value != nil) {
        NSPoint point = NSZeroPoint;
        [value getValue:&point];
        return point;
    }
    NSRect frame = self.accessibilityFrame;
    return NSMakePoint(frame.origin.x + frame.size.width * 0.5,
                       frame.origin.y + frame.size.height * 0.5);
}

- (void)setAccessibilityActivationPoint:(NSPoint)point
{
    NSValue *value = [NSValue valueWithBytes:&point objCType:@encode(NSPoint)];
    objc_setAssociatedObject(self, &PearsAccessibilityActivationPointKey,
                             value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSString *)accessibilityLabel
{
    return objc_getAssociatedObject(self, &PearsAccessibilityLabelKey);
}

- (void)setAccessibilityLabel:(NSString *)label
{
    objc_setAssociatedObject(self, &PearsAccessibilityLabelKey, label,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (NSString *)accessibilityTitle
{
    return objc_getAssociatedObject(self, &PearsAccessibilityTitleKey);
}

- (void)setAccessibilityTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsAccessibilityTitleKey, title,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (id)accessibilityParent
{
    return PearsAccessibilityParent(self);
}

- (void)setAccessibilityParent:(id)parent
{
    id oldParent = PearsAccessibilityParent(self);
    if (oldParent == parent)
        return;
    PearsSetAccessibilityParent(self, parent);
    if (oldParent != nil)
        NSAccessibilityPostNotification(
            oldParent, NSAccessibilityChildrenChangedNotification);
    if (parent != nil)
        NSAccessibilityPostNotification(
            parent, NSAccessibilityChildrenChangedNotification);
}

- (NSArray *)accessibilityChildren
{
    return objc_getAssociatedObject(self, &PearsAccessibilityChildrenKey);
}

- (void)setAccessibilityChildren:(NSArray *)children
{
    NSArray *safeChildren = [children isKindOfClass:[NSArray class]] ? children : @[];
    NSArray *oldChildren = self.accessibilityChildren;
    for (id child in oldChildren) {
        if (![safeChildren containsObject:child] &&
            [child isKindOfClass:[NSAccessibilityElement class]] &&
            PearsAccessibilityParent(child) == self)
            PearsSetAccessibilityParent(child, nil);
    }
    objc_setAssociatedObject(self, &PearsAccessibilityChildrenKey, safeChildren,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    for (id child in safeChildren) {
        if ([child isKindOfClass:[NSAccessibilityElement class]])
            PearsSetAccessibilityParent(child, self);
    }
    NSAccessibilityPostNotification(
        self, NSAccessibilityChildrenChangedNotification);
}

- (NSArray *)accessibilityChildrenInNavigationOrder
{
    return objc_getAssociatedObject(self, &PearsAccessibilityNavigationChildrenKey);
}

- (void)setAccessibilityChildrenInNavigationOrder:(NSArray *)children
{
    objc_setAssociatedObject(self, &PearsAccessibilityNavigationChildrenKey, children,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (void)accessibilityAddChildElement:(id)element
{
    if (![element isKindOfClass:[NSAccessibilityElement class]])
        return;

    NSArray *children = self.accessibilityChildren;
    if (children == nil)
        children = @[];
    if (![children containsObject:element])
        self.accessibilityChildren = [children arrayByAddingObject:element];
}

- (id)accessibilityHitTest:(NSPoint)point
{
    NSHashTable *visited = [NSHashTable hashTableWithOptions:
        NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPointerPersonality];
    return [self _pearsAccessibilityHitTest:point visited:visited];
}

- (id)_pearsAccessibilityHitTest:(NSPoint)point visited:(NSHashTable *)visited
{
    if ([visited containsObject:self])
        return nil;
    [visited addObject:self];
    // Navigation order is for sequential traversal, not visual stacking.
    NSArray *children = self.accessibilityChildren;
    NSArray *orderedChildren = self.accessibilityChildrenInNavigationOrder;
    if (orderedChildren.count == 0)
        orderedChildren = children;
    for (id child in [orderedChildren reverseObjectEnumerator]) {
        if (![child respondsToSelector:@selector(accessibilityHitTest:)])
            continue;
        if ([child isKindOfClass:[NSAccessibilityElement class]]) {
            NSRect childFrame = PearsAccessibilityResolvedFrameInScreen(child);
            if (!NSPointInRect(point, childFrame))
                continue;
        }
        id hit = [child isKindOfClass:[NSAccessibilityElement class]]
            ? [(NSAccessibilityElement *)child
                _pearsAccessibilityHitTest:point visited:visited]
            : [child accessibilityHitTest:point];
        if (hit != nil)
            return hit;
    }
    if (!self.isAccessibilityElement ||
        !NSPointInRect(point, PearsAccessibilityResolvedFrameInScreen(self)))
        return nil;
    return self;
}

- (NSString *)accessibilityHelp
{
    return objc_getAssociatedObject(self, &PearsAccessibilityHelpKey);
}

- (void)setAccessibilityHelp:(NSString *)help
{
    objc_setAssociatedObject(self, &PearsAccessibilityHelpKey, help,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (NSString *)accessibilityRoleDescription
{
    return objc_getAssociatedObject(self, &PearsAccessibilityRoleDescriptionKey);
}

- (void)setAccessibilityRoleDescription:(NSString *)description
{
    objc_setAssociatedObject(self, &PearsAccessibilityRoleDescriptionKey, description,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (id)accessibilityValue
{
    return objc_getAssociatedObject(self, &PearsAccessibilityValueKey);
}

- (void)setAccessibilityValue:(id)value
{
    objc_setAssociatedObject(self, &PearsAccessibilityValueKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (signed char)accessibilityPerformCancel
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformCancel");
}

- (signed char)accessibilityPerformConfirm
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformConfirm");
}

- (signed char)accessibilityPerformDecrement
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformDecrement");
}

- (signed char)accessibilityPerformDelete
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformDelete");
}

- (signed char)accessibilityPerformIncrement
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformIncrement");
}

- (signed char)accessibilityPerformPick
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformPick");
}

- (signed char)accessibilityPerformPress
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformPress");
}

- (signed char)accessibilityPerformRaise
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformRaise");
}

- (signed char)accessibilityPerformShowAlternateUI
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformShowAlternateUI");
}

- (signed char)accessibilityPerformShowDefaultUI
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformShowDefaultUI");
}

- (signed char)accessibilityPerformShowMenu
{
    return PearsAccessibilityDispatchAction(self, @"accessibilityPerformShowMenu");
}

@end
