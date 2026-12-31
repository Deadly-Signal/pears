// SPDX-License-Identifier: MIT
// Basic state and completion coverage for the smaller controller helpers.
#import <AppKit/NSDocumentCustomConfirmationDialogSettings.h>
#import <AppKit/NSViewControllerPresentationAnimatorObject.h>
#import <AppKit/NSMoveHelper.h>

int main(void)
{
    NSDocumentCustomConfirmationDialogSettings *settings =
        [[NSDocumentCustomConfirmationDialogSettings alloc] init];
    [settings setTitle:@"Save changes?"];
    [settings setExplanation:@"The document has edits."];
    [settings addButtonWithTitle:@"Save" action:nil];
    if (![settings.title isEqualToString:@"Save changes?"] ||
        ![settings.explanation isEqualToString:@"The document has edits."] ||
        settings.buttons.count != 1)
        return 1;

    NSMoveHelper *helper = [[NSMoveHelper alloc] init];
    if (helper.isAnimating || !helper.shouldSkipAnimation)
        return 2;
    [helper setUpAnimation];
    if (!helper.isAnimating)
        return 3;
    [helper interruptRunningAnimationIfNeeded];
    if (helper.isAnimating)
        return 4;

    NSViewControllerPresentationAnimatorObject *animator =
        [[NSViewControllerPresentationAnimatorObject alloc] init];
    __block BOOL completed = NO;
    animator.completionHandler = ^{ completed = YES; };
    [animator animateDismissalOfViewController:nil fromViewController:nil];
    return completed ? 0 : 5;
}
