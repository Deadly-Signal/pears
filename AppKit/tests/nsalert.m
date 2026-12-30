// SPDX-License-Identifier: MIT
// Exercise NSAlert button responses through a lightweight sheet host.
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSView.h>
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

int main(void)
{
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Replace file?";
    alert.informativeText = @"This cannot be undone.";
    alert.alertStyle = 2;
    NSImage *alertIcon = [[NSImage alloc] initWithSize:NSMakeSize(48.0, 56.0)];
    alert.icon = alertIcon;
    alert.showsHelp = YES;
    alert.helpAnchor = @"replace";
    NSAttributedString *styled =
        [[NSAttributedString alloc] initWithString:@"Replace file?"];
    alert.attributedMessageText = styled;
    NSButton *cancel = [alert addButtonWithTitle:@"Cancel"];
    NSButton *confirm = [alert addButtonWithTitle:@"Replace"];
    NSButton *other = [alert addButtonWithTitle:@"Keep Both"];
    NSButton *tooMany = [alert addButtonWithTitle:@"Extra"];
    alert.showsSuppressionButton = YES;
    NSAlert *factory = [NSAlert alertWithMessageText:@"Ready"
                                       defaultButton:@"OK"
                                     alternateButton:nil
                                         otherButton:nil
                        informativeTextWithFormat:@"Count %d", 3];
    AlertSheetWindow *parent = [[AlertSheetWindow alloc]
        initWithContentRect:NSZeroRect styleMask:0 backing:2 defer:NO];
    __block long long response = -1;
    [alert beginSheetModalForWindow:parent
                  completionHandler:^(long long value) { response = value; }];
    BOOL sheetWasCreated = parent.testSheet == alert.window;
    BOOL iconWasLaidOut = NO;
    for (NSView *view in alert.window.contentView.subviews) {
        if ([view isKindOfClass:[NSImageView class]]) {
            NSImageView *imageView = (NSImageView *)view;
            iconWasLaidOut = imageView.image == alertIcon &&
                imageView.frame.size.width == 48.0 &&
                imageView.frame.size.height == 56.0;
        }
    }
    alert.alertStyle = NSInformationalAlertStyle;
    BOOL customIconSurvivedStyleChange = alert.icon == alertIcon;
    alert.alertStyle = NSCriticalAlertStyle;
    customIconSurvivedStyleChange = customIconSurvivedStyleChange && alert.icon == alertIcon;
    [confirm performClick:nil];
    return alert.buttons.count == 3 && cancel != nil && confirm != nil &&
           other != nil && tooMany == nil && sheetWasCreated &&
           alert.icon == alertIcon && iconWasLaidOut && customIconSurvivedStyleChange &&
           response == NSAlertSecondButtonReturn &&
           [alert runModal] == NSAlertSecondButtonReturn &&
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
