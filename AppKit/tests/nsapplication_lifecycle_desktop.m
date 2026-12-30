// SPDX-License-Identifier: MIT
// Focused activation and presentation-policy lifecycle checks.
#import <AppKit/NSApplication.h>

@interface LifecycleDelegateProbe : NSObject
@property (nonatomic) NSUInteger willActivateCount;
@property (nonatomic) NSUInteger didActivateCount;
@property (nonatomic) NSUInteger willDeactivateCount;
@property (nonatomic) NSUInteger didDeactivateCount;
- (void)applicationWillBecomeActive:(NSApplication *)application;
- (void)applicationDidBecomeActive:(NSApplication *)application;
- (void)applicationWillResignActive:(NSApplication *)application;
- (void)applicationDidResignActive:(NSApplication *)application;
@end

@implementation LifecycleDelegateProbe
- (void)applicationWillBecomeActive:(NSApplication *)application
{ (void)application; self.willActivateCount++; }
- (void)applicationDidBecomeActive:(NSApplication *)application
{ (void)application; self.didActivateCount++; }
- (void)applicationWillResignActive:(NSApplication *)application
{ (void)application; self.willDeactivateCount++; }
- (void)applicationDidResignActive:(NSApplication *)application
{ (void)application; self.didDeactivateCount++; }
@end

@interface NSApplication (LifecycleFixture)
- (void)setDelegate:(id)delegate;
@end

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    LifecycleDelegateProbe *delegate = [[LifecycleDelegateProbe alloc] init];
    [application setDelegate:delegate];

    if (application.activationPolicy != NSApplicationActivationPolicyRegular ||
        ![application setActivationPolicy:NSApplicationActivationPolicyAccessory] ||
        application.activationPolicy != NSApplicationActivationPolicyAccessory ||
        [application setActivationPolicy:(NSApplicationActivationPolicy)-1] ||
        [application setActivationPolicy:(NSApplicationActivationPolicy)3])
        return 1;

    [application activate];
    [application activate];
    if (!application.isActive || delegate.willActivateCount != 1 ||
        delegate.didActivateCount != 1)
        return 2;

    if (![application setActivationPolicy:NSApplicationActivationPolicyProhibited] ||
        application.isActive || delegate.willDeactivateCount != 1 ||
        delegate.didDeactivateCount != 1)
        return 3;
    [application activate];
    if (application.isActive)
        return 4;

    if (![application setActivationPolicy:NSApplicationActivationPolicyRegular])
        return 5;
    [application activate];
    [application deactivate];
    if (application.isActive || delegate.willActivateCount != 2 ||
        delegate.didActivateCount != 2 || delegate.willDeactivateCount != 2 ||
        delegate.didDeactivateCount != 2)
        return 6;

    application.presentationOptions = NSApplicationPresentationHideDock |
        NSApplicationPresentationHideMenuBar;
    NSApplicationPresentationOptions valid = NSApplicationPresentationHideDock |
        NSApplicationPresentationHideMenuBar;
    if (application.presentationOptions != valid)
        return 7;
    application.presentationOptions = NSApplicationPresentationHideMenuBar;
    if (application.presentationOptions != valid)
        return 8;
    application.presentationOptions = valid |
        NSApplicationPresentationAutoHideDock;
    if (application.presentationOptions != valid)
        return 9;
    application.presentationOptions = NSApplicationPresentationDefault;
    return application.presentationOptions == NSApplicationPresentationDefault ? 0 : 10;
}
