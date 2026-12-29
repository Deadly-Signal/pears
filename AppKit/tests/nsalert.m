// SPDX-License-Identifier: MIT
// Cross-link NSAlert state and button construction; no modal UI is asserted.
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSAttributedString.h>

int main(void)
{
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Replace file?";
    alert.informativeText = @"This cannot be undone.";
    alert.alertStyle = 2;
    alert.showsHelp = YES;
    alert.helpAnchor = @"replace";
    NSAttributedString *styled =
        [[NSAttributedString alloc] initWithString:@"Replace file?"];
    alert.attributedMessageText = styled;
    NSButton *cancel = [alert addButtonWithTitle:@"Cancel"];
    NSButton *confirm = [alert addButtonWithTitle:@"Replace"];
    alert.showsSuppressionButton = YES;
    NSAlert *factory = [NSAlert alertWithMessageText:@"Ready"
                                       defaultButton:@"OK"
                                     alternateButton:nil
                                         otherButton:nil
                        informativeTextWithFormat:@"Count %d", 3];
    return alert.buttons.count == 2 && cancel != nil && confirm != nil &&
           [alert.messageText isEqualToString:@"Replace file?"] &&
           [alert.informativeText isEqualToString:@"This cannot be undone."] &&
           [alert.attributedMessageText.string isEqualToString:@"Replace file?"] &&
           alert.alertStyle == 2 && alert.showsHelp &&
           alert.showsSuppressionButton &&
           alert.suppressionButton != nil &&
           [alert.helpAnchor isEqualToString:@"replace"] &&
           factory.buttons.count == 1 &&
           [factory.informativeText isEqualToString:@"Count 3"]
        ? 0 : 1;
}
