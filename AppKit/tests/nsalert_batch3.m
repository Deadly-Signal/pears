// SPDX-License-Identifier: MIT
// Regression coverage for NSAlert control rows and reusable modal state.
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <assert.h>

@interface NSAlert (NSAlertBatch3Testing)
- (void)alertButtonSelected:(NSButton *)button;
@end

int main(void)
{
    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = NSCriticalAlertStyle;
    alert.messageText = @"Critical title";
    alert.informativeText = @"Details";
    NSButton *accept = [alert addButtonWithTitle:@"Resolve"];
    assert(accept != nil);
    alert.showsHelp = YES;
    alert.showsSuppressionButton = YES;
    NSWindow *window = alert.window;
    assert(window != nil);
    NSButton *help = (NSButton *)[window.contentView.subviews objectAtIndex:3];
    // Help and suppression controls occupy distinct rows above the actions.
    assert(help.frame.origin.y > accept.frame.origin.y);

    NSButton *suppression = alert.suppressionButton;
    [alert alertButtonSelected:suppression];
    assert(suppression.state != 0);
    alert.showsSuppressionButton = NO;
    alert.showsSuppressionButton = YES;
    assert(alert.suppressionButton == suppression);
    assert(suppression.state != 0);

    alert.alertStyle = NSInformationalAlertStyle;
    assert(alert.window == window);

    NSAlert *keyAlert = [[NSAlert alloc] init];
    NSButton *continueButton = [keyAlert addButtonWithTitle:@"Continue"];
    NSButton *cancelButton = [keyAlert addButtonWithTitle:@"Cancel"];
    (void)keyAlert.window;
    assert([continueButton.keyEquivalent isEqualToString:@"\r"]);
    assert([cancelButton.keyEquivalent isEqualToString:@"\e"]);
    return 0;
}
