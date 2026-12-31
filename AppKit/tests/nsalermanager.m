// SPDX-License-Identifier: MIT
// Focused model checks for alert actions, response mapping and suppression state.
#import <AppKit/NSAlertAction.h>
#import <AppKit/NSAlertController.h>
#import <AppKit/NSAlert.h>
#import <Foundation/NSArray.h>

int main(void)
{
    __block NSInteger fired = 0;
    NSAlertAction *action = [NSAlertAction actionWithTitle:@"Continue" style:0
                                                   handler:^(NSAlertAction *sender) {
        if ([sender.title isEqualToString:@"Continue"])
            fired++;
    }];
    action.keyEquivalent = @"\r";
    NSAlertAction *copy = [action copy];
    if (!copy.enabled || ![copy.title isEqualToString:@"Continue"] ||
        ![copy.keyEquivalent isEqualToString:@"\r"])
        return 1;
    if (![copy _fireOffAction] || fired != 1)
        return 2;
    copy.enabled = NO;
    if ([copy _fireOffAction] || fired != 1)
        return 3;

    NSAlertController *controller =
        [NSAlertController alertControllerWithTitle:@"Confirm" message:@"Proceed?"
                                      preferredStyle:0];
    controller.identifier = @"pearOS.alert-manager.test";
    [controller addAction:action];
    if (controller.actions.count != 1 ||
        [controller _actionForModalResponse:NSAlertFirstButtonReturn] != action)
        return 4;
    controller.suppressed = YES;
    if (!controller.isSuppressed)
        return 5;
    [NSAlertController resetSuppressedAlertControllerWithIdentifier:controller.identifier];
    if (controller.isSuppressed)
        return 6;
    return 0;
}
