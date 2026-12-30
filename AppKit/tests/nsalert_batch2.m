// SPDX-License-Identifier: MIT
// Focused regression coverage for measured NSAlert content and response state.
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <assert.h>
#import <math.h>

@interface NSAlert (NSAlertBatch2Testing)
- (void)alertButtonSelected:(NSButton *)button;
@end

int main(void)
{
    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = NSInformationalAlertStyle;
    alert.messageText = @"A short alert title";
    alert.informativeText =
        @"A longer explanation that must wrap within the measured alert column.";
    NSButton *first = [alert addButtonWithTitle:@"Continue"];
    NSButton *second = [alert addButtonWithTitle:@"Cancel"];
    alert.showsSuppressionButton = YES;
    alert.showsHelp = YES;

    NSView *accessory = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 180.0, 36.0)];
    alert.accessoryView = accessory;
    NSWindow *window = alert.window;
    assert(window != nil && window.contentView != nil);
    assert(first.frame.size.width >= 72.0 && second.frame.size.width >= 72.0);
    assert(first.frame.origin.x < second.frame.origin.x);
    assert(accessory.frame.size.width == 180.0);
    assert(accessory.frame.size.height == 36.0);
    assert(alert.suppressionButton != nil);
    assert(isfinite(window.frame.size.width) && window.frame.size.width > 0.0);
    assert(isfinite(window.frame.size.height) && window.frame.size.height > 0.0);

    [alert alertButtonSelected:alert.suppressionButton];
    assert(alert.suppressionButton.state != 0);
    [alert alertButtonSelected:first];
    [alert alertButtonSelected:second];
    alert.showsSuppressionButton = NO;
    assert(alert.suppressionButton.state != 0);
    alert.alertStyle = NSCriticalAlertStyle;
    assert(alert.window != nil);
    return 0;
}
