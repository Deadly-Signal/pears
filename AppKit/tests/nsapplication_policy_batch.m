// SPDX-License-Identifier: MIT
// Focused activation, Dock/Services, and policy integration checks.
#import <AppKit/NSApplication.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>

@interface PolicyDelegateProbe : NSObject
@property (nonatomic, strong) NSMenu *dockMenu;
@property (nonatomic) NSUInteger dockQueries;
@property (nonatomic) NSUInteger actionCount;
- (NSMenu *)applicationDockMenu:(NSApplication *)application;
- (void)policyAction:(id)sender;
- (BOOL)validateMenuItem:(id)item;
@end

@implementation PolicyDelegateProbe
- (NSMenu *)applicationDockMenu:(NSApplication *)application
{
    (void)application;
    self.dockQueries++;
    return self.dockMenu;
}
- (void)policyAction:(id)sender { (void)sender; self.actionCount++; }
- (BOOL)validateMenuItem:(id)item { (void)item; return YES; }
@end

@interface NSApplication (PolicyBatchPrivate)
- (void)setDelegate:(id)delegate;
@end

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    PolicyDelegateProbe *delegate = [[PolicyDelegateProbe alloc] init];
    delegate.dockMenu = [[NSMenu alloc] initWithTitle:@"Dock"];
    [application setDelegate:delegate];
    application.dockMenu = [[NSMenu alloc] initWithTitle:@"Fallback"];
    if ([application applicationDockMenu:application] != delegate.dockMenu ||
        delegate.dockQueries != 1)
        return 1;

    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:@"Action"
        action:@selector(policyAction:) keyEquivalent:@""];
    [item setTarget:delegate];
    if (![application validateMenuItem:item] ||
        ![application sendAction:item.action to:item.target from:item] ||
        delegate.actionCount != 1)
        return 2;

    if (![application setActivationPolicy:NSApplicationActivationPolicyAccessory] ||
        application.activationPolicy != NSApplicationActivationPolicyAccessory ||
        ![application setActivationPolicy:NSApplicationActivationPolicyRegular])
        return 3;
    application.presentationOptions = NSApplicationPresentationHideDock |
        NSApplicationPresentationHideMenuBar;
    if (application.presentationOptions != (NSApplicationPresentationHideDock |
        NSApplicationPresentationHideMenuBar))
        return 4;
    application.presentationOptions = NSApplicationPresentationDefault;
    return application.presentationOptions == NSApplicationPresentationDefault ? 0 : 5;
}
