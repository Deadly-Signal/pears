// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibility.h>
#import <Foundation/NSDictionary.h>
#import <dispatch/dispatch.h>
#import <dlfcn.h>
#import <objc/runtime.h>

static char PearsAccessibilityActionHandlerKey;
static char PearsAccessibilityNotificationHandlerKey;

void NSAccessibilitySetActionHandler(NSAccessibilityActionHandler handler)
{
    objc_setAssociatedObject([NSString class], &PearsAccessibilityActionHandlerKey,
                             handler, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

void NSAccessibilitySetNotificationHandler(
    NSAccessibilityNotificationHandler handler)
{
    objc_setAssociatedObject([NSString class],
                             &PearsAccessibilityNotificationHandlerKey,
                             handler, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

// Service discovery is intentionally optional: desktop apps must remain
// usable when no accessibility daemon is running.
static void PearsAccessibilityServicePostNotification(id element,
                                                       NSString *notification)
{
    typedef void (*PearsPostNotification)(id, NSString *);
    static PearsPostNotification post;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        post = (PearsPostNotification)dlsym(
            RTLD_DEFAULT, "PearsAccessibilityServicePostNotification");
        if (post == NULL)
            post = (PearsPostNotification)dlsym(
                RTLD_DEFAULT, "PearsAccessibilityPostNotification");
    });
    if (post != NULL) {
        post(element, notification);
    } else {
        Class serviceClass = NSClassFromString(@"PearsAccessibilityService");
        SEL serviceSelector = NSSelectorFromString(
            @"postNotificationForElement:notification:");
        if (serviceClass == Nil ||
            ![serviceClass respondsToSelector:serviceSelector]) {
            serviceClass = NSClassFromString(@"PearOSAccessibilityService");
        }
        if (serviceClass != Nil &&
            [serviceClass respondsToSelector:serviceSelector]) {
            IMP implementation =
                [serviceClass methodForSelector:serviceSelector];
            ((void (*)(id, SEL, id, NSString *))implementation)(
                serviceClass, serviceSelector, element, notification);
        } else {
            // TODO: Bind to the finalized pearOS service IPC protocol when exported.
        }
    }
}

// Keep the role values equal to their public AppKit identifier strings.
NSAccessibilityRole const NSAccessibilityGroupRole =
    @"NSAccessibilityGroupRole";
NSAccessibilityRole const NSAccessibilityImageRole =
    @"NSAccessibilityImageRole";
NSAccessibilityRole const NSAccessibilityButtonRole =
    @"NSAccessibilityButtonRole";
NSAccessibilityRole const NSAccessibilityToolbarRole =
    @"NSAccessibilityToolbarRole";

NSAccessibilityRole const NSAccessibilityApplicationRole =
    @"NSAccessibilityApplicationRole";
NSAccessibilityRole const NSAccessibilityWindowRole =
    @"NSAccessibilityWindowRole";
NSAccessibilityRole const NSAccessibilitySheetRole =
    @"NSAccessibilitySheetRole";
NSAccessibilityRole const NSAccessibilityDialogRole =
    @"NSAccessibilityDialogRole";
NSAccessibilityRole const NSAccessibilityTextFieldRole =
    @"NSAccessibilityTextFieldRole";
NSAccessibilityRole const NSAccessibilityTextAreaRole =
    @"NSAccessibilityTextAreaRole";
NSAccessibilityRole const NSAccessibilityStaticTextRole =
    @"NSAccessibilityStaticTextRole";
NSAccessibilityRole const NSAccessibilityCheckBoxRole =
    @"NSAccessibilityCheckBoxRole";
NSAccessibilityRole const NSAccessibilityRadioButtonRole =
    @"NSAccessibilityRadioButtonRole";
NSAccessibilityRole const NSAccessibilityPopUpButtonRole =
    @"NSAccessibilityPopUpButtonRole";
NSAccessibilityRole const NSAccessibilityMenuButtonRole =
    @"NSAccessibilityMenuButtonRole";
NSAccessibilityRole const NSAccessibilityMenuRole =
    @"NSAccessibilityMenuRole";
NSAccessibilityRole const NSAccessibilityMenuItemRole =
    @"NSAccessibilityMenuItemRole";
NSAccessibilityRole const NSAccessibilityTableRole =
    @"NSAccessibilityTableRole";
NSAccessibilityRole const NSAccessibilityRowRole =
    @"NSAccessibilityRowRole";
NSAccessibilityRole const NSAccessibilityColumnRole =
    @"NSAccessibilityColumnRole";
NSAccessibilityRole const NSAccessibilityCellRole =
    @"NSAccessibilityCellRole";
NSAccessibilityRole const NSAccessibilityListRole =
    @"NSAccessibilityListRole";
NSAccessibilityRole const NSAccessibilityOutlineRole =
    @"NSAccessibilityOutlineRole";
NSAccessibilityRole const NSAccessibilitySliderRole =
    @"NSAccessibilitySliderRole";
NSAccessibilityRole const NSAccessibilityValueIndicatorRole =
    @"NSAccessibilityValueIndicatorRole";
NSAccessibilityRole const NSAccessibilityProgressIndicatorRole =
    @"NSAccessibilityProgressIndicatorRole";
NSAccessibilityRole const NSAccessibilityScrollAreaRole =
    @"NSAccessibilityScrollAreaRole";
NSAccessibilityRole const NSAccessibilityScrollBarRole =
    @"NSAccessibilityScrollBarRole";
NSAccessibilityRole const NSAccessibilityTabGroupRole =
    @"NSAccessibilityTabGroupRole";
NSAccessibilityRole const NSAccessibilityTabRole =
    @"NSAccessibilityTabRole";
NSAccessibilityRole const NSAccessibilityLinkRole =
    @"NSAccessibilityLinkRole";
NSAccessibilityRole const NSAccessibilityDisclosureTriangleRole =
    @"NSAccessibilityDisclosureTriangleRole";
NSAccessibilityRole const NSAccessibilityStepperRole =
    @"NSAccessibilityStepperRole";

NSString * const NSAccessibilityFocusedUIElementChangedNotification =
    @"NSFocusedUIElementChanged";
NSString * const NSAccessibilitySelectedChildrenChangedNotification =
    @"NSSelectedChildrenChanged";
NSString * const NSAccessibilityChildrenChangedNotification =
    @"NSChildrenChanged";

void NSAccessibilityPostNotification(id element, NSString *notification)
{
    if (element == nil || notification == nil)
        return;
    NSAccessibilityNotificationHandler handler = objc_getAssociatedObject(
        [NSString class], &PearsAccessibilityNotificationHandlerKey);
    if (handler != nil)
        handler(element, notification);
    typedef void (*PearsPostNotification)(id, NSString *);
    static PearsPostNotification post;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        post = (PearsPostNotification)dlsym(
            RTLD_NEXT, "NSAccessibilityPostNotification");
        if (post == NULL)
            post = (PearsPostNotification)dlsym(
                RTLD_DEFAULT, "_NSAccessibilityPostNotification");
        if (post == NULL)
            post = (PearsPostNotification)dlsym(
                RTLD_DEFAULT, "PearsAccessibilityPostNotification");
    });
    if (post != NULL)
        post(element, notification);
    else
        PearsAccessibilityServicePostNotification(element, notification);
}

NSString *NSAccessibilityRoleDescription(NSAccessibilityRole role,
                                        NSString *subrole)
{
    static NSDictionary<NSString *, NSString *> *roleDescriptions;
    static NSDictionary<NSString *, NSString *> *subroleDescriptions;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        roleDescriptions = @{
            @"NSAccessibilityApplicationRole": @"application",
            @"NSAccessibilityWindowRole": @"window",
            @"NSAccessibilitySheetRole": @"sheet",
            @"NSAccessibilityDialogRole": @"dialog",
            @"NSAccessibilityGroupRole": @"group",
            @"NSAccessibilityImageRole": @"image",
            @"NSAccessibilityButtonRole": @"button",
            @"NSAccessibilityToolbarRole": @"toolbar",
            @"NSAccessibilityTextFieldRole": @"text field",
            @"NSAccessibilityTextAreaRole": @"text entry area",
            @"NSAccessibilityStaticTextRole": @"text",
            @"NSAccessibilityCheckBoxRole": @"checkbox",
            @"NSAccessibilityRadioButtonRole": @"radio button",
            @"NSAccessibilityPopUpButtonRole": @"pop-up button",
            @"NSAccessibilityMenuButtonRole": @"menu button",
            @"NSAccessibilityMenuRole": @"menu",
            @"NSAccessibilityMenuItemRole": @"menu item",
            @"NSAccessibilityTableRole": @"table",
            @"NSAccessibilityRowRole": @"row",
            @"NSAccessibilityColumnRole": @"column",
            @"NSAccessibilityCellRole": @"cell",
            @"NSAccessibilityListRole": @"list",
            @"NSAccessibilityOutlineRole": @"outline",
            @"NSAccessibilitySliderRole": @"slider",
            @"NSAccessibilityValueIndicatorRole": @"value indicator",
            @"NSAccessibilityProgressIndicatorRole": @"progress indicator",
            @"NSAccessibilityScrollAreaRole": @"scroll area",
            @"NSAccessibilityScrollBarRole": @"scroll bar",
            @"NSAccessibilityTabGroupRole": @"tab group",
            @"NSAccessibilityTabRole": @"tab",
            @"NSAccessibilityLinkRole": @"link",
            @"NSAccessibilityDisclosureTriangleRole": @"disclosure triangle",
            @"NSAccessibilityStepperRole": @"stepper",
        };
        subroleDescriptions = @{
            @"NSAccessibilityCloseButtonSubrole": @"close button",
            @"NSAccessibilityMinimizeButtonSubrole": @"minimize button",
            @"NSAccessibilityZoomButtonSubrole": @"zoom button",
            @"NSAccessibilityToolbarButtonSubrole": @"toolbar button",
            @"NSAccessibilityFullScreenButtonSubrole": @"full screen button",
            @"NSAccessibilitySecureTextFieldSubrole": @"secure text field",
            @"NSAccessibilityStandardWindowButtonSubrole": @"window button",
            @"NSAccessibilityHelpTagSubrole": @"help tag",
            @"NSAccessibilityRowHeaderSubrole": @"row header",
            @"NSAccessibilitySortButtonSubrole": @"sort button",
        };
    });

    if (subrole.length != 0) {
        NSString *description = subroleDescriptions[subrole];
        if (description != nil) {
            return description;
        }
    }
    if (role.length != 0) {
        NSString *description = roleDescriptions[role];
        if (description != nil) {
            return description;
        }
    }
    return role ?: @"";
}
