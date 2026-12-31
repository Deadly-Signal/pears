// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibility.h>
#import <Foundation/NSDictionary.h>
#import <dispatch/dispatch.h>
#import <dlfcn.h>
#import <objc/runtime.h>

static char PearsAccessibilityActionHandlerKey;
static char PearsAccessibilityNotificationHandlerKey;
static char PearsAccessibilityCustomRotorsKey;

void NSAccessibilitySetActionHandler(NSAccessibilityActionHandler handler)
{
    @synchronized ([NSString class]) {
        objc_setAssociatedObject([NSString class],
                                 &PearsAccessibilityActionHandlerKey,
                                 handler, OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
}

void NSAccessibilitySetNotificationHandler(
    NSAccessibilityNotificationHandler handler)
{
    @synchronized ([NSString class]) {
        objc_setAssociatedObject([NSString class],
                                 &PearsAccessibilityNotificationHandlerKey,
                                 handler, OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
}

@implementation NSObject (NSAccessibilityCustomRotors)
- (NSArray *)accessibilityCustomRotors
{
    return objc_getAssociatedObject(self, &PearsAccessibilityCustomRotorsKey);
}
- (void)setAccessibilityCustomRotors:(NSArray *)rotors
{
    objc_setAssociatedObject(self, &PearsAccessibilityCustomRotorsKey,
                             [rotors copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
}
@end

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
        // TODO: Forward via pearOS accessibility IPC when its client API is exported.
    }
}

// Keep the role values equal to their public AppKit identifier strings.
NSAccessibilityRole const NSAccessibilityGroupRole = @"AXGroup";
NSAccessibilityRole const NSAccessibilityImageRole =
    @"AXImage";
NSAccessibilityRole const NSAccessibilityButtonRole =
    @"AXButton";
NSAccessibilityRole const NSAccessibilityToolbarRole =
    @"AXToolbar";

NSAccessibilityRole const NSAccessibilityApplicationRole =
    @"AXApplication";
NSAccessibilityRole const NSAccessibilityWindowRole =
    @"AXWindow";
NSAccessibilityRole const NSAccessibilitySheetRole =
    @"AXSheet";
NSAccessibilityRole const NSAccessibilityDialogRole =
    @"AXDialog";
NSAccessibilityRole const NSAccessibilityTextFieldRole =
    @"AXTextField";
NSAccessibilityRole const NSAccessibilityTextAreaRole =
    @"AXTextArea";
NSAccessibilityRole const NSAccessibilityStaticTextRole =
    @"AXStaticText";
NSAccessibilityRole const NSAccessibilityCheckBoxRole =
    @"AXCheckBox";
NSAccessibilityRole const NSAccessibilityRadioButtonRole =
    @"AXRadioButton";
NSAccessibilityRole const NSAccessibilityPopUpButtonRole =
    @"AXPopUpButton";
NSAccessibilityRole const NSAccessibilityMenuButtonRole =
    @"AXMenuButton";
NSAccessibilityRole const NSAccessibilityMenuRole =
    @"AXMenu";
NSAccessibilityRole const NSAccessibilityMenuItemRole =
    @"AXMenuItem";
NSAccessibilityRole const NSAccessibilityTableRole =
    @"AXTable";
NSAccessibilityRole const NSAccessibilityRowRole =
    @"AXRow";
NSAccessibilityRole const NSAccessibilityColumnRole =
    @"AXColumn";
NSAccessibilityRole const NSAccessibilityCellRole =
    @"AXCell";
NSAccessibilityRole const NSAccessibilityListRole =
    @"AXList";
NSAccessibilityRole const NSAccessibilityOutlineRole =
    @"AXOutline";
NSAccessibilityRole const NSAccessibilitySliderRole =
    @"AXSlider";
NSAccessibilityRole const NSAccessibilityValueIndicatorRole =
    @"AXValueIndicator";
NSAccessibilityRole const NSAccessibilityProgressIndicatorRole =
    @"AXProgressIndicator";
NSAccessibilityRole const NSAccessibilityScrollAreaRole =
    @"AXScrollArea";
NSAccessibilityRole const NSAccessibilityScrollBarRole =
    @"AXScrollBar";
NSAccessibilityRole const NSAccessibilityTabGroupRole =
    @"AXTabGroup";
NSAccessibilityRole const NSAccessibilityTabRole =
    @"AXTab";
NSAccessibilityRole const NSAccessibilityLinkRole =
    @"AXLink";
NSAccessibilityRole const NSAccessibilityDisclosureTriangleRole =
    @"AXDisclosureTriangle";
NSAccessibilityRole const NSAccessibilityStepperRole =
    @"AXIncrementor";
NSString * const NSAccessibilitySystemDialogSubrole = @"AXSystemDialog";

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
    NSAccessibilityNotificationHandler handler;
    @synchronized ([NSString class]) {
        handler = objc_getAssociatedObject(
            [NSString class], &PearsAccessibilityNotificationHandlerKey);
    }
    if (handler != nil)
        handler(element, notification);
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
            @"AXApplication": @"application",
            @"AXWindow": @"window",
            @"AXSheet": @"sheet",
            @"AXDialog": @"dialog",
            @"AXGroup": @"group",
            @"AXImage": @"image",
            @"AXButton": @"button",
            @"AXToolbar": @"toolbar",
            @"AXTextField": @"text field",
            @"AXTextArea": @"text entry area",
            @"AXStaticText": @"text",
            @"AXCheckBox": @"checkbox",
            @"AXRadioButton": @"radio button",
            @"AXPopUpButton": @"pop-up button",
            @"AXMenuButton": @"menu button",
            @"AXMenu": @"menu",
            @"AXMenuItem": @"menu item",
            @"AXTable": @"table",
            @"AXRow": @"row",
            @"AXColumn": @"column",
            @"AXCell": @"cell",
            @"AXList": @"list",
            @"AXOutline": @"outline",
            @"AXSlider": @"slider",
            @"AXValueIndicator": @"value indicator",
            @"AXProgressIndicator": @"progress indicator",
            @"AXScrollArea": @"scroll area",
            @"AXScrollBar": @"scroll bar",
            @"AXTabGroup": @"tab group",
            @"AXTab": @"tab",
            @"AXLink": @"link",
            @"AXDisclosureTriangle": @"disclosure triangle",
            @"AXIncrementor": @"stepper",
        };
        subroleDescriptions = @{
            @"AXCloseButton": @"close button",
            @"AXMinimizeButton": @"minimize button",
            @"AXZoomButton": @"zoom button",
            @"AXToolbarButton": @"toolbar button",
            @"AXFullScreenButton": @"full screen button",
            @"AXSecureTextField": @"secure text field",
            @"AXStandardWindowButton": @"window button",
            @"AXHelpTag": @"help tag",
            @"AXRowHeader": @"row header",
            @"AXSortButton": @"sort button",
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
