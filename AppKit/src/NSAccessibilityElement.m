// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityElement.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

// Tahoe's NSAccessibilityElement has no instance ivars; associated values keep
// this selected API slice from changing its eight-byte instance layout.
static char PearsAccessibilityRoleKey;
static char PearsAccessibilityFrameKey;
static char PearsAccessibilityFrameInParentSpaceKey;
static char PearsAccessibilityElementKey;
static char PearsAccessibilityFocusedKey;
static char PearsAccessibilityActivationPointKey;
static char PearsAccessibilityLabelKey;
static char PearsAccessibilityTitleKey;
static char PearsAccessibilityChildrenKey;
static char PearsAccessibilityNavigationChildrenKey;
static char PearsAccessibilityHelpKey;
static char PearsAccessibilityRoleDescriptionKey;
static char PearsAccessibilityValueKey;
static NSMapTable *PearsAccessibilityParents;

// The Tahoe wrappers send through a private accessibility action runtime and
// then return false. This framework does not yet have that runtime bridge, so
// keep the public fallback truthful until an action transport is available.
static signed char PearsAccessibilityActionFallback(void)
{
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
    objc_setAssociatedObject(self, &PearsAccessibilityFocusedKey,
                             @(focused != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
    PearsSetAccessibilityParent(self, parent);
}

- (NSArray *)accessibilityChildren
{
    return objc_getAssociatedObject(self, &PearsAccessibilityChildrenKey);
}

- (void)setAccessibilityChildren:(NSArray *)children
{
    objc_setAssociatedObject(self, &PearsAccessibilityChildrenKey, children,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    for (id child in children) {
        if ([child isKindOfClass:[NSAccessibilityElement class]])
            PearsSetAccessibilityParent(child, self);
    }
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
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformConfirm
{
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformDecrement
{
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformDelete
{
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformIncrement
{
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformPick
{
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformPress
{
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformRaise
{
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformShowAlternateUI
{
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformShowDefaultUI
{
    return PearsAccessibilityActionFallback();
}

- (signed char)accessibilityPerformShowMenu
{
    return PearsAccessibilityActionFallback();
}

@end
