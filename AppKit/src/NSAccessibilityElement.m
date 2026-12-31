// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityElement.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSHashTable.h>
#import <Foundation/NSDictionary.h>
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
static char PearsAccessibilityIdentifierKey;
static char PearsAccessibilityCustomActionsKey;
static id PearsAccessibilityParent(id element);
static NSMapTable *PearsAccessibilityParents;
static __weak id PearsAccessibilityFocusedElement;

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
        id current = PearsAccessibilityFocusedElement;
        if (focused != 0) {
            if (current != nil && current != self)
                objc_setAssociatedObject(current, &PearsAccessibilityFocusedKey,
                                         @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            PearsAccessibilityFocusedElement = self;
        } else if (current == self) {
            PearsAccessibilityFocusedElement = nil;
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
    if (!NSPointInRect(point, PearsAccessibilityResolvedFrameInScreen(self)))
        return nil;
    [visited addObject:self];
    NSArray *children = self.accessibilityChildren;
    // Child insertion order is back-to-front; hit testing follows frontmost first.
    for (id child in [children reverseObjectEnumerator]) {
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
    return self.isAccessibilityElement ? self : nil;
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

- (NSString *)accessibilityIdentifier
{
    return objc_getAssociatedObject(self, &PearsAccessibilityIdentifierKey);
}

- (void)setAccessibilityIdentifier:(NSString *)identifier
{
    objc_setAssociatedObject(self, &PearsAccessibilityIdentifierKey, identifier,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (NSArray *)accessibilityCustomActions
{
    return objc_getAssociatedObject(self, &PearsAccessibilityCustomActionsKey);
}

- (void)setAccessibilityCustomActions:(NSArray *)actions
{
    objc_setAssociatedObject(self, &PearsAccessibilityCustomActionsKey,
                             [actions copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (NSArray *)accessibilityAttributeNames
{
    return @[@"AXRole", @"AXLabel", @"AXTitle", @"AXValue", @"AXHelp",
             @"AXRoleDescription", @"AXEnabled", @"AXFocused", @"AXSelected",
             @"AXChildren", @"AXChildrenInNavigationOrder", @"AXPosition",
             @"AXSize", @"AXFrame", @"AXFrameInParentSpace", @"AXActivationPoint",
             @"AXParent", @"AXWindow", @"AXTopLevelUIElement", @"AXIdentifier",
             @"AXCustomActions", @"AXCustomRotors"];
}

- (id)accessibilityAttributeValue:(NSString *)attribute
{
    if ([attribute isEqualToString:@"AXRole"]) return self.accessibilityRole;
    if ([attribute isEqualToString:@"AXLabel"]) return self.accessibilityLabel;
    if ([attribute isEqualToString:@"AXTitle"]) return self.accessibilityTitle;
    if ([attribute isEqualToString:@"AXValue"]) return self.accessibilityValue;
    if ([attribute isEqualToString:@"AXHelp"]) return self.accessibilityHelp;
    if ([attribute isEqualToString:@"AXRoleDescription"])
        return self.accessibilityRoleDescription ?:
            NSAccessibilityRoleDescription(self.accessibilityRole, nil);
    if ([attribute isEqualToString:@"AXEnabled"]) return @YES;
    if ([attribute isEqualToString:@"AXFocused"]) return @(self.isAccessibilityFocused);
    if ([attribute isEqualToString:@"AXSelected"]) return @(self.isAccessibilitySelected);
    if ([attribute isEqualToString:@"AXChildren"]) return self.accessibilityChildren ?: @[];
    if ([attribute isEqualToString:@"AXChildrenInNavigationOrder"])
        return self.accessibilityChildrenInNavigationOrder ?: self.accessibilityChildren ?: @[];
    if ([attribute isEqualToString:@"AXPosition"])
        return [NSValue valueWithPoint:self.accessibilityFrame.origin];
    if ([attribute isEqualToString:@"AXSize"])
        return [NSValue valueWithSize:self.accessibilityFrame.size];
    if ([attribute isEqualToString:@"AXFrame"])
        return [NSValue valueWithRect:PearsAccessibilityResolvedFrameInScreen(self)];
    if ([attribute isEqualToString:@"AXFrameInParentSpace"])
        return [NSValue valueWithRect:self.accessibilityFrameInParentSpace];
    if ([attribute isEqualToString:@"AXActivationPoint"])
        return [NSValue valueWithPoint:self.accessibilityActivationPoint];
    if ([attribute isEqualToString:@"AXParent"]) return self.accessibilityParent;
    if ([attribute isEqualToString:@"AXWindow"])
        return [self.accessibilityParent respondsToSelector:@selector(accessibilityWindow)]
            ? [self.accessibilityParent valueForKey:@"accessibilityWindow"] : nil;
    if ([attribute isEqualToString:@"AXTopLevelUIElement"])
        return [self.accessibilityParent respondsToSelector:
                    @selector(accessibilityTopLevelUIElement)]
            ? [self.accessibilityParent valueForKey:@"accessibilityTopLevelUIElement"]
            : self.accessibilityParent;
    if ([attribute isEqualToString:@"AXIdentifier"]) return self.accessibilityIdentifier;
    if ([attribute isEqualToString:@"AXCustomActions"])
        return self.accessibilityCustomActions ?: @[];
    if ([attribute isEqualToString:@"AXCustomRotors"])
        return self.accessibilityCustomRotors ?: @[];
    return nil;
}

- (NSArray *)accessibilityActionNames
{
    return @[@"AXCancel", @"AXConfirm", @"AXDecrement", @"AXDelete",
             @"AXIncrement", @"AXPick", @"AXPress", @"AXRaise",
             @"AXShowAlternateUI", @"AXShowDefaultUI", @"AXShowMenu"];
}

- (signed char)accessibilityIsAttributeSettable:(NSString *)attribute
{
    return [@[@"AXLabel", @"AXTitle", @"AXValue", @"AXHelp",
              @"AXRoleDescription", @"AXFocused", @"AXSelected",
              @"AXIdentifier", @"AXCustomActions", @"AXCustomRotors"]
        containsObject:attribute];
}

- (void)accessibilitySetValue:(id)value forAttribute:(NSString *)attribute
{
    if ([attribute isEqualToString:@"AXLabel"]) self.accessibilityLabel = value;
    else if ([attribute isEqualToString:@"AXTitle"]) self.accessibilityTitle = value;
    else if ([attribute isEqualToString:@"AXValue"]) self.accessibilityValue = value;
    else if ([attribute isEqualToString:@"AXHelp"]) self.accessibilityHelp = value;
    else if ([attribute isEqualToString:@"AXRoleDescription"])
        self.accessibilityRoleDescription = value;
    else if ([attribute isEqualToString:@"AXFocused"])
        self.accessibilityFocused = [value boolValue];
    else if ([attribute isEqualToString:@"AXSelected"])
        self.accessibilitySelected = [value boolValue];
    else if ([attribute isEqualToString:@"AXIdentifier"])
        self.accessibilityIdentifier = value;
    else if ([attribute isEqualToString:@"AXCustomActions"])
        self.accessibilityCustomActions = value;
    else if ([attribute isEqualToString:@"AXCustomRotors"])
        self.accessibilityCustomRotors = value;
}

- (void)accessibilityPerformAction:(NSString *)action
{
    NSDictionary *selectors = @{
        @"AXCancel": @"accessibilityPerformCancel",
        @"AXConfirm": @"accessibilityPerformConfirm",
        @"AXDecrement": @"accessibilityPerformDecrement",
        @"AXDelete": @"accessibilityPerformDelete",
        @"AXIncrement": @"accessibilityPerformIncrement",
        @"AXPick": @"accessibilityPerformPick",
        @"AXPress": @"accessibilityPerformPress",
        @"AXRaise": @"accessibilityPerformRaise",
        @"AXShowAlternateUI": @"accessibilityPerformShowAlternateUI",
        @"AXShowDefaultUI": @"accessibilityPerformShowDefaultUI",
        @"AXShowMenu": @"accessibilityPerformShowMenu",
    };
    NSString *selectorName = selectors[action];
    if (selectorName != nil)
        (void)PearsAccessibilityDispatchAction(self, selectorName);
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
