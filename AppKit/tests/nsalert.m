// SPDX-License-Identifier: MIT
// Exercise NSAlert button responses through a lightweight sheet host.
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSView.h>
#import <AppKit/NSTextField.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSAttributedString.h>

@interface AlertSheetWindow : NSWindow {
    NSWindow *_sheet;
    void (^_sheetCompletion)(NSInteger);
}
@property (readonly) NSWindow *testSheet;
- (void)beginSheet:(NSWindow *)sheet completionHandler:(void (^)(NSInteger))handler;
- (void)endSheet:(NSWindow *)sheet returnCode:(NSInteger)returnCode;
@end

@implementation AlertSheetWindow
- (NSWindow *)testSheet { return _sheet; }
- (void)beginSheet:(NSWindow *)sheet completionHandler:(void (^)(NSInteger))handler
{
    _sheet = sheet;
    _sheetCompletion = [handler copy];
}
- (void)endSheet:(NSWindow *)sheet returnCode:(NSInteger)returnCode
{
    if (sheet != _sheet)
        return;
    _sheet = nil;
    void (^completion)(NSInteger) = _sheetCompletion;
    _sheetCompletion = nil;
    if (completion != nil)
        completion(returnCode);
}
@end

@interface AlertHelpDelegate : NSObject
@property (nonatomic, strong) NSAlert *receivedAlert;
- (signed char)alertShowHelp:(NSAlert *)alert;
@end

@implementation AlertHelpDelegate
- (signed char)alertShowHelp:(NSAlert *)alert
{
    self.receivedAlert = alert;
    return alert.helpAnchor.length > 0;
}
@end

int main(void)
{
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Replace file?";
    alert.informativeText = @"This cannot be undone.";
    alert.alertStyle = 2;
    NSImage *alertIcon = [[NSImage alloc] initWithSize:NSMakeSize(48.0, 56.0)];
    alert.icon = alertIcon;
    NSWindow *iconAssignmentWindow = alert.window;
    NSRect iconAssignmentFrame = alertIcon.size.width > 0.0 ?
        alert.window.frame : NSZeroRect;
    alert.icon = alertIcon;
    BOOL identicalIconAssignmentPreservesLayout =
        alert.window == iconAssignmentWindow &&
        NSEqualRects(alert.window.frame, iconAssignmentFrame);
    alert.showsHelp = YES;
    alert.helpAnchor = @"replace";
    AlertHelpDelegate *helpDelegate = [[AlertHelpDelegate alloc] init];
    alert.delegate = helpDelegate;
    NSAttributedString *styled =
        [[NSAttributedString alloc] initWithString:@"Replace file?"];
    alert.attributedMessageText = styled;
    BOOL attributedMessageReachesRenderedField = NO;
    for (NSView *view in alert.window.contentView.subviews) {
        if ([view isKindOfClass:[NSTextField class]] &&
            [[(NSTextField *)view attributedStringValue].string
                isEqualToString:styled.string])
            attributedMessageReachesRenderedField = YES;
    }
    NSButton *cancel = [alert addButtonWithTitle:@"Cancel"];
    NSButton *confirm = [alert addButtonWithTitle:@"Replace"];
    NSButton *other = [alert addButtonWithTitle:@"Keep Both"];
    NSButton *tooMany = [alert addButtonWithTitle:@"Extra"];
    BOOL buttonReturnTagsArePublicResponses =
        cancel.tag == NSAlertFirstButtonReturn &&
        confirm.tag == NSAlertSecondButtonReturn &&
        other.tag == NSAlertThirdButtonReturn;
    BOOL firstButtonIsDefaultAction =
        [cancel.keyEquivalent isEqualToString:@"\r"] &&
        confirm.keyEquivalent.length == 0 &&
        other.keyEquivalent.length == 0;
    NSAlert *customTagAlert = [[NSAlert alloc] init];
    NSButton *customTagButton = [customTagAlert addButtonWithTitle:@"Continue"];
    customTagButton.tag = 42;
    __block long long customTagResponse = -1;
    [customTagAlert beginSheetModalForWindow:[[AlertSheetWindow alloc]
        initWithContentRect:NSZeroRect styleMask:0 backing:2 defer:NO]
        completionHandler:^(long long value) { customTagResponse = value; }];
    [customTagButton performClick:nil];
    BOOL customButtonTagDoesNotChangeResponse =
        customTagResponse == NSAlertFirstButtonReturn;
    NSAlert *buttonLimitAlert = [[NSAlert alloc] init];
    NSButton *limitFirst = [buttonLimitAlert addButtonWithTitle:@"One"];
    NSButton *limitSecond = [buttonLimitAlert addButtonWithTitle:@"Two"];
    NSButton *limitThird = [buttonLimitAlert addButtonWithTitle:@"Three"];
    NSButton *limitFourth = [buttonLimitAlert addButtonWithTitle:@"Four"];
    alert.showsSuppressionButton = YES;
    NSAlert *factory = [NSAlert alertWithMessageText:@"Ready"
                                       defaultButton:@"OK"
                                     alternateButton:nil
                                         otherButton:nil
                        informativeTextWithFormat:@"Count %d", 3];
    NSAlert *unknownError = [NSAlert alertWithError:nil];
    NSAlert *invalidStyleAlert = [[NSAlert alloc] init];
    invalidStyleAlert.alertStyle = 99;
    NSAlert *shortTextAlert = [[NSAlert alloc] init];
    shortTextAlert.messageText = @"Short";
    shortTextAlert.informativeText = @"One line";
    NSWindow *shortTextWindow = shortTextAlert.window;
    NSAlert *wrappedTextAlert = [[NSAlert alloc] init];
    wrappedTextAlert.messageText =
        @"This alert message is intentionally long enough to wrap into multiple measured lines.";
    wrappedTextAlert.informativeText =
        @"The informative message also uses measured glyph widths and line wrapping.";
    NSWindow *wrappedTextWindow = wrappedTextAlert.window;
    BOOL textLayoutUsesMeasuredWrapping = shortTextWindow != nil &&
        wrappedTextWindow != nil &&
        wrappedTextWindow.frame.size.width >= shortTextWindow.frame.size.width &&
        wrappedTextWindow.frame.size.height > shortTextWindow.frame.size.height;
    NSAlert *informationalGeometryAlert = [[NSAlert alloc] init];
    informationalGeometryAlert.alertStyle = NSInformationalAlertStyle;
    NSWindow *informationalGeometryWindow = informationalGeometryAlert.window;
    NSAlert *criticalGeometryAlert = [[NSAlert alloc] init];
    criticalGeometryAlert.alertStyle = NSCriticalAlertStyle;
    NSWindow *criticalGeometryWindow = criticalGeometryAlert.window;
    BOOL alertStylesSelectDistinctTextColumnWidths =
        informationalGeometryWindow != nil && criticalGeometryWindow != nil &&
        criticalGeometryWindow.contentView.frame.size.width >
            informationalGeometryWindow.contentView.frame.size.width;
    NSAlert *buttonGeometryAlert = [[NSAlert alloc] init];
    NSButton *shortButton = [buttonGeometryAlert addButtonWithTitle:@"OK"];
    NSButton *longButton = [buttonGeometryAlert
        addButtonWithTitle:@"Apply changes to every selected document"];
    NSWindow *buttonGeometryWindow = buttonGeometryAlert.window;
    BOOL buttonsUseMeasuredWidthAndTrailingPlacement =
        buttonGeometryWindow != nil &&
        shortButton.frame.size.width >= 72.0 &&
        longButton.frame.size.width > shortButton.frame.size.width &&
        longButton.frame.size.width <= 220.0 &&
        longButton.frame.origin.x > shortButton.frame.origin.x &&
        longButton.frame.origin.x + longButton.frame.size.width <
            buttonGeometryWindow.contentView.frame.size.width;
    NSAlert *resizedAlert = [[NSAlert alloc] init];
    resizedAlert.messageText = @"Brief";
    NSWindow *initiallySizedWindow = resizedAlert.window;
    NSRect initialPanelFrame = initiallySizedWindow.frame;
    resizedAlert.messageText =
        @"A much longer alert message expands across multiple measured lines and must resize the existing panel.";
    NSWindow *resizedWindow = resizedAlert.window;
    NSRect resizedPanelFrame = resizedWindow.frame;
    BOOL panelTracksRecomputedContent =
        resizedWindow == initiallySizedWindow &&
        resizedPanelFrame.size.height > initialPanelFrame.size.height &&
        resizedPanelFrame.size.width >= initialPanelFrame.size.width &&
        resizedPanelFrame.origin.y + resizedPanelFrame.size.height ==
            initialPanelFrame.origin.y + initialPanelFrame.size.height;
    NSAlert *accessoryAlert = [[NSAlert alloc] init];
    NSView *accessory = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 160.0, 36.0)];
    accessoryAlert.accessoryView = accessory;
    NSWindow *accessoryWindow = accessoryAlert.window;
    NSRect installedAccessoryFrame = accessory.frame;
    BOOL accessoryHasDedicatedCenteredRow =
        installedAccessoryFrame.origin.x ==
            (accessoryWindow.frame.size.width - installedAccessoryFrame.size.width) * 0.5 &&
        installedAccessoryFrame.origin.y >= 0.0 &&
        installedAccessoryFrame.origin.y + installedAccessoryFrame.size.height <
            accessoryWindow.frame.size.height;
    accessory.frame = NSMakeRect(7.0, 9.0, 160.0, 36.0);
    NSWindow *accessoryReflowWindow = accessoryAlert.window;
    BOOL accessoryCallerSizeSurvivesReflow =
        accessoryReflowWindow == accessoryWindow &&
        accessory.frame.size.width == 160.0 &&
        accessory.frame.size.height == 36.0 &&
        accessory.frame.origin.x ==
            (accessoryWindow.frame.size.width - 160.0) * 0.5;
    accessoryAlert.accessoryView = accessory;
    BOOL identicalAccessoryDidNotRelayout =
        accessoryAlert.window == accessoryWindow &&
        NSEqualRects(accessory.frame, installedAccessoryFrame);
    NSView *replacementAccessory = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 180.0, 52.0)];
    accessoryAlert.accessoryView = replacementAccessory;
    NSRect replacementFrame = replacementAccessory.frame;
    BOOL replacementAccessoryWasInstalled =
        accessoryAlert.window == accessoryWindow &&
        replacementFrame.origin.x ==
            (accessoryWindow.frame.size.width - replacementFrame.size.width) * 0.5 &&
        replacementFrame.size.height == 52.0 &&
        [accessoryAlert.window.contentView.subviews
            containsObject:replacementAccessory] &&
        ![accessoryAlert.window.contentView.subviews containsObject:accessory];
    AlertSheetWindow *parent = [[AlertSheetWindow alloc]
        initWithContentRect:NSZeroRect styleMask:0 backing:2 defer:NO];
    __block long long response = -1;
    [alert beginSheetModalForWindow:parent
                  completionHandler:^(long long value) { response = value; }];
    BOOL sheetWasCreated = parent.testSheet == alert.window;
    __block BOOL reentrantSheetAttached = NO;
    NSAlert *reentrantAlert = [[NSAlert alloc] init];
    [reentrantAlert addButtonWithTitle:@"Continue"];
    NSAlert *reentrantNextAlert = [[NSAlert alloc] init];
    [reentrantNextAlert addButtonWithTitle:@"Done"];
    [reentrantAlert beginSheetModalForWindow:parent completionHandler:^(long long value) {
        (void)value;
        [reentrantNextAlert beginSheetModalForWindow:parent
                                   completionHandler:nil];
        reentrantSheetAttached = parent.testSheet == reentrantNextAlert.window;
    }];
    [(NSButton *)reentrantAlert.buttons[0] performClick:nil];
    BOOL reentrantSheetCanFinish = reentrantSheetAttached &&
        parent.testSheet == reentrantNextAlert.window;
    [(NSButton *)reentrantNextAlert.buttons[0] performClick:nil];
    __block long long reusedResponse = -1;
    [alert beginSheetModalForWindow:parent
                  completionHandler:^(long long value) { reusedResponse = value; }];
    BOOL reusedAlertWasPresented = parent.testSheet == alert.window;
    [(NSButton *)alert.buttons[0] performClick:nil];
    reusedAlertWasPresented = reusedAlertWasPresented &&
        reusedResponse == NSAlertFirstButtonReturn;
    BOOL iconWasLaidOut = NO;
    NSButton *helpButton = nil;
    BOOL suppressionRowWasSized = NO;
    for (NSView *view in alert.window.contentView.subviews) {
        if ([view isKindOfClass:[NSImageView class]]) {
            NSImageView *imageView = (NSImageView *)view;
            iconWasLaidOut = imageView.image == alertIcon &&
                imageView.frame.size.width == 48.0 &&
                imageView.frame.size.height == 56.0;
        }
        if ([view isKindOfClass:[NSButton class]] &&
            ((NSButton *)view).bezelStyle == NSHelpButtonBezelStyle)
            helpButton = (NSButton *)view;
        if (view == alert.suppressionButton)
            suppressionRowWasSized = view.frame.size.width > 100.0 &&
                view.frame.size.height >= 20.0 &&
                ((NSButton *)view).title.length > 0;
    }
    if (helpButton != nil)
        [helpButton performClick:nil];
    BOOL helpCallbackReceivedAlert = helpButton != nil &&
        helpDelegate.receivedAlert == alert &&
        [helpDelegate.receivedAlert.helpAnchor isEqualToString:@"replace"];
    BOOL helpButtonUsesDedicatedNonresponseTag =
        helpButton.tag == NSAlertHelpButtonTag;
    helpButton.tag = NSAlertFirstButtonReturn;
    helpDelegate.receivedAlert = nil;
    [helpButton performClick:nil];
    BOOL helpButtonTagCannotSelectAlertAction =
        helpDelegate.receivedAlert == nil;
    helpButton.tag = NSAlertHelpButtonTag;
    [helpButton performClick:nil];
    helpCallbackReceivedAlert = helpCallbackReceivedAlert &&
        helpDelegate.receivedAlert == alert;
    [alert.suppressionButton performClick:nil];
    BOOL suppressionStateToggled = alert.suppressionButton.state == 1;
    [alert.suppressionButton performClick:nil];
    suppressionStateToggled = suppressionStateToggled &&
        alert.suppressionButton.state == 0;
    NSButton *retainedSuppressionButton = alert.suppressionButton;
    retainedSuppressionButton.state = 1;
    alert.showsSuppressionButton = NO;
    BOOL hiddenSuppressionButtonWasRetained =
        alert.suppressionButton == retainedSuppressionButton;
    alert.showsSuppressionButton = YES;
    BOOL suppressionStateSurvivedVisibilityChange =
        alert.suppressionButton == retainedSuppressionButton &&
        alert.suppressionButton.state == 1;
    alert.alertStyle = NSInformationalAlertStyle;
    BOOL customIconSurvivedStyleChange = alert.icon == alertIcon;
    alert.alertStyle = NSCriticalAlertStyle;
    customIconSurvivedStyleChange = customIconSurvivedStyleChange && alert.icon == alertIcon;
    alert.icon = nil;
    BOOL clearingCustomIconRestoresStyleDefault = alert.icon != alertIcon;
    alert.icon = alertIcon;
    NSImage *precomposedCriticalIcon = [NSImage imageNamed:@"IconAlertCautionBadge"];
    NSImage *applicationIcon = [NSImage imageNamed:@"NSApplicationIcon"];
    NSImage *cautionIcon = [NSImage imageNamed:@"NSCaution"];
    NSAlert *criticalDefaults = [[NSAlert alloc] init];
    criticalDefaults.alertStyle = NSCriticalAlertStyle;
    BOOL criticalDefaultUsesAvailableResources = YES;
    if (precomposedCriticalIcon != nil) {
        criticalDefaultUsesAvailableResources =
            criticalDefaults.icon == precomposedCriticalIcon;
    } else if (applicationIcon != nil && cautionIcon != nil) {
        criticalDefaultUsesAvailableResources = criticalDefaults.icon != nil &&
            criticalDefaults.icon != applicationIcon &&
            criticalDefaults.icon != cautionIcon &&
            criticalDefaults.icon.size.width == 64.0 &&
            criticalDefaults.icon.size.height == 64.0;
    } else {
        criticalDefaultUsesAvailableResources = criticalDefaults.icon == cautionIcon;
    }
    [confirm performClick:nil];
    return alert.buttons.count == 3 && cancel != nil && confirm != nil &&
            buttonReturnTagsArePublicResponses &&
            firstButtonIsDefaultAction &&
           customButtonTagDoesNotChangeResponse &&
           limitFirst != nil && limitSecond != nil && limitThird != nil &&
           limitFourth == nil && buttonLimitAlert.buttons.count == 3 &&
           other != nil && tooMany == nil && sheetWasCreated &&
            alert.icon == alertIcon && iconWasLaidOut && customIconSurvivedStyleChange &&
            identicalIconAssignmentPreservesLayout &&
            clearingCustomIconRestoresStyleDefault &&
           response == NSAlertSecondButtonReturn &&
           [alert runModal] == NSAlertSecondButtonReturn &&
           [alert.messageText isEqualToString:@"Replace file?"] &&
           [alert.informativeText isEqualToString:@"This cannot be undone."] &&
             [alert.attributedMessageText.string isEqualToString:@"Replace file?"] &&
             attributedMessageReachesRenderedField &&
           alert.alertStyle == 2 && alert.showsHelp &&
           alert.showsSuppressionButton &&
           alert.suppressionButton != nil &&
           [alert.helpAnchor isEqualToString:@"replace"] &&
            helpCallbackReceivedAlert && helpButtonUsesDedicatedNonresponseTag &&
            helpButtonTagCannotSelectAlertAction && suppressionRowWasSized &&
             suppressionStateToggled && criticalDefaultUsesAvailableResources &&
            hiddenSuppressionButtonWasRetained &&
            suppressionStateSurvivedVisibilityChange &&
               textLayoutUsesMeasuredWrapping && reentrantSheetCanFinish &&
               alertStylesSelectDistinctTextColumnWidths &&
              buttonsUseMeasuredWidthAndTrailingPlacement &&
                panelTracksRecomputedContent &&
              identicalAccessoryDidNotRelayout && replacementAccessoryWasInstalled &&
               accessoryHasDedicatedCenteredRow &&
               accessoryCallerSizeSurvivesReflow &&
             reusedAlertWasPresented &&
            factory.buttons.count == 1 &&
            [factory.informativeText isEqualToString:@"Count 3"] &&
            [unknownError.messageText isEqualToString:@"An unknown error occurred."] &&
            invalidStyleAlert.alertStyle == NSWarningAlertStyle
         ? 0 : 1;
}
