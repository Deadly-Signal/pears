// SPDX-License-Identifier: MIT
// Exercises the live NSAccessibilityElement attribute and action bridge.
#import <AppKit/NSAccessibilityElement.h>

static signed char actionCount;
static signed char serviceActionCount;
static signed char serviceNotificationCount;
static signed char bridgeActionCount;
static signed char bridgeNotificationCount;

static signed char HandleBridgeAction(id element, NSString *action)
{
    (void)element;
    bridgeActionCount++;
    return [action isEqualToString:@"accessibilityPerformCancel"];
}

static void HandleBridgeNotification(id element, NSString *notification)
{
    (void)element;
    (void)notification;
    bridgeNotificationCount++;
}

@interface PearsAccessibilityService : NSObject
+ (signed char)performActionForElement:(id)element action:(NSString *)action;
+ (void)postNotificationForElement:(id)element notification:(NSString *)notification;
@end

@implementation PearsAccessibilityService
+ (signed char)performActionForElement:(id)element action:(NSString *)action
{
    (void)element;
    serviceActionCount++;
    return [action isEqualToString:@"accessibilityPerformPress"];
}
+ (void)postNotificationForElement:(id)element notification:(NSString *)notification
{
    (void)element;
    (void)notification;
    serviceNotificationCount++;
}
@end

static signed char (^HandleAction)(NSString *) = ^signed char(NSString *action)
{
    actionCount++;
    return [action isEqualToString:@"accessibilityPerformPress"];
};

int main(void)
{
    NSAccessibilitySetActionHandler(^signed char(id element, NSString *action) {
        return HandleBridgeAction(element, action);
    });
    NSAccessibilitySetNotificationHandler(^void(id element, NSString *notification) {
        HandleBridgeNotification(element, notification);
    });
    NSAccessibilityElement *parent = [[NSAccessibilityElement alloc] init];
    NSAccessibilityElement *first = [NSAccessibilityElement
        accessibilityElementWithRole:NSAccessibilityButtonRole
                               frame:NSMakeRect(2, 4, 10, 12)
                               label:@"Run"
                              parent:parent];
    NSAccessibilityElement *second = [[NSAccessibilityElement alloc] init];
    [parent accessibilityAddChildElement:first];
    [parent accessibilityAddChildElement:second];
    if (first.accessibilityParent != parent ||
        parent.accessibilityChildren.count != 2 ||
        parent.accessibilityChildrenInNavigationOrder.count != 0)
        return 1;
    if ([parent accessibilityHitTest:NSMakePoint(3, 5)] != first ||
        [parent accessibilityHitTest:NSMakePoint(100, 100)] != nil)
        return 6;
    second.accessibilityFrame = NSMakeRect(2, 4, 10, 12);
    parent.accessibilityChildrenInNavigationOrder = @[second, first];
    if ([parent accessibilityHitTest:NSMakePoint(3, 5)] != second)
        return 11;
    parent.accessibilityChildrenInNavigationOrder = @[];
    first.accessibilityFrameInParentSpace = NSMakeRect(20, 30, 10, 12);
    parent.accessibilityFrame = NSMakeRect(100, 200, 40, 50);
    if ([parent accessibilityHitTest:NSMakePoint(121, 231)] != first ||
        [parent accessibilityHitTest:NSMakePoint(3, 5)] != nil)
        return 8;
    parent.accessibilityFrame = NSZeroRect;
    first.accessibilityFrameInParentSpace = NSZeroRect;
    first.accessibilityFrame = NSMakeRect(2, 4, 10, 12);
    first.accessibilityChildrenInNavigationOrder = @[second, first];
    if (first.accessibilityChildrenInNavigationOrder.firstObject != second)
        return 2;
    first.accessibilityActionHandler = ^signed char(NSString *action) {
        return HandleAction(action);
    };
    if (!first.accessibilityPerformPress || first.accessibilityPerformCancel ||
        actionCount != 2)
        return 3;
    if (!first.accessibilityPerformCancel || bridgeActionCount != 1)
        return 12;
    NSAccessibilitySetActionHandler(nil);
    first.accessibilityFocused = YES;
    if (!first.isAccessibilityFocused)
        return 4;
    second.accessibilityFocused = YES;
    if (first.isAccessibilityFocused || !second.isAccessibilityFocused)
        return 5;
    first.accessibilitySelected = YES;
    if (!first.isAccessibilitySelected)
        return 7;
    NSAccessibilityElement *serviceElement = [[NSAccessibilityElement alloc] init];
    signed char notificationsBeforeServiceElement = serviceNotificationCount;
    if (![serviceElement accessibilityPerformPress] ||
        [serviceElement accessibilityPerformCancel] || serviceActionCount != 2)
        return 9;
    serviceElement.accessibilitySelected = YES;
    if (serviceNotificationCount != notificationsBeforeServiceElement + 1)
        return 10;
    if (bridgeNotificationCount == 0)
        return 13;
    NSAccessibilitySetActionHandler(nil);
    NSAccessibilitySetNotificationHandler(nil);
    return 0;
}
