// SPDX-License-Identifier: MIT
// Focused NSControl target/action routing fixture.
#import <AppKit/NSApplication.h>
#import <AppKit/NSControl.h>

@interface ControlActionApplication : NSApplication
@property (nonatomic) SEL receivedAction;
@property (nonatomic, strong) id receivedSender;
@property (nonatomic) id receivedTarget;
- (BOOL)sendAction:(SEL)action to:(id)target from:(id)sender;
@end

@implementation ControlActionApplication
- (BOOL)sendAction:(SEL)action to:(id)target from:(id)sender
{
    self.receivedAction = action;
    self.receivedTarget = target;
    self.receivedSender = sender;
    return YES;
}
@end

@interface ControlActionTarget : NSObject
@property (nonatomic, strong) id receivedSender;
- (void)activate:(id)sender;
@end

@implementation ControlActionTarget
- (void)activate:(id)sender { self.receivedSender = sender; }
@end

int main(void)
{
    NSApplication *savedApplication = NSApp;
    ControlActionApplication *application = [ControlActionApplication new];
    NSApp = application;

    NSControl *control = [[NSControl alloc] initWithFrame:NSZeroRect];
    ControlActionTarget *target = [ControlActionTarget new];
    control.action = @selector(activate:);
    control.target = target;
    control.continuous = NO;
    if (control.isContinuous)
        return 5;
    control.stringValue = @"Accessible";
    if (![control.accessibilityTitle isEqualToString:@"Accessible"] ||
        ![control.accessibilityValue isEqual:@"Accessible"] ||
        !control.isAccessibilityElement)
        return 6;
    if (![control sendAction:control.action to:control.target] ||
        target.receivedSender != control)
        return 1;

    control.target = nil;
    if (![control sendAction:control.action to:nil] ||
        application.receivedAction != control.action ||
        application.receivedTarget != nil ||
        application.receivedSender != control)
        return 2;

    control.enabled = NO;
    application.receivedSender = nil;
    [control performClick:nil];
    if (application.receivedSender != nil)
        return 3;
    if ([control sendAction:NULL to:nil])
        return 4;

    NSApp = savedApplication;
    return 0;
}
