// SPDX-License-Identifier: MIT
// Cross-link and exercise the accessibility view/window bridge.
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSAccessibilityElement.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>

@interface NSObject (PearsAccessibilityTest)
@property (readonly) id accessibilityRole;
@property (readonly) id accessibilityValue;
@property (readonly) id accessibilityParent;
@property (readonly) NSArray *accessibilityChildren;
@property (readonly) NSRect accessibilityFrame;
- (id)accessibilityHitTest:(NSPoint)point;
@end

static unsigned int notificationCount;

int main(void)
{
    NSWindow *window = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(40, 50, 320, 220)
                  styleMask:0
                    backing:NSBackingStoreBuffered
                      defer:NO];
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 320, 220)];
    NSTextField *text = [[NSTextField alloc] initWithFrame:NSMakeRect(12, 30, 120, 24)];
    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(12, 70, 100, 28)];
    [window setContentView:root];
    [root addSubview:text];
    [root addSubview:button];
    text.stringValue = @"Accessible";
    button.title = @"Run";
    NSObject *accessibilityRoot = root;
    NSObject *accessibilityText = text;
    NSObject *accessibilityWindow = window;

    if (![accessibilityRoot.accessibilityRole
            isEqualToString:NSAccessibilityGroupRole] ||
        ![accessibilityText.accessibilityRole
            isEqualToString:NSAccessibilityTextFieldRole] ||
        ![accessibilityText.accessibilityValue isEqual:@"Accessible"] ||
        [accessibilityRoot.accessibilityChildren count] != 2 ||
        accessibilityRoot.accessibilityParent != window ||
        [accessibilityWindow.accessibilityChildren firstObject] != root)
        return 1;

    NSRect textFrame = accessibilityText.accessibilityFrame;
    if (textFrame.size.width != 120 || textFrame.size.height != 24)
        return 2;
    NSPoint center = NSMakePoint(NSMidX(textFrame), NSMidY(textFrame));
    if ([accessibilityRoot accessibilityHitTest:center] != text)
        return 3;

    NSAccessibilitySetNotificationHandler(^(id element, NSString *notification) {
        (void)element;
        if ([notification isEqualToString:
                NSAccessibilityFocusedUIElementChangedNotification] ||
            [notification isEqualToString:
                NSAccessibilityChildrenChangedNotification])
            notificationCount++;
    });
    NSAccessibilityElement *element = [[NSAccessibilityElement alloc] init];
    element.accessibilityFocused = YES;
    element.accessibilityChildren = @[text];
    if (notificationCount < 2)
        return 4;
    NSAccessibilitySetNotificationHandler(nil);

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Actions"];
    NSMenuItem *item = [menu addItemWithTitle:@"Open"
                                       action:NULL
                                keyEquivalent:@""];
    NSObject *accessibilityMenu = menu;
    NSObject *accessibilityItem = item;
    if (![accessibilityMenu.accessibilityRole
            isEqualToString:NSAccessibilityMenuRole] ||
        ![accessibilityItem.accessibilityRole
            isEqualToString:NSAccessibilityMenuItemRole] ||
        accessibilityItem.accessibilityParent != menu)
        return 5;
    return 0;
}
