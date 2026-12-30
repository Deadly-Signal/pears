// SPDX-License-Identifier: MIT
// Batch coverage for alert layout/actions, print-info validation, and page-layout
// and print-operation presentation forwarding.
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSPageLayout.h>
#import <AppKit/NSPrintInfo.h>
#import <AppKit/NSPrintOperation.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSAttributedString.h>
#import <assert.h>

@interface BatchSheetHost : NSWindow
- (NSWindow *)activeSheet;
- (void)beginSheet:(NSWindow *)sheet completionHandler:(void (^)(NSInteger))handler;
- (void)endSheet:(NSWindow *)sheet returnCode:(NSInteger)code;
@end
@implementation BatchSheetHost {
    NSWindow *_sheet;
    void (^_handler)(NSInteger);
}
- (NSWindow *)activeSheet { return _sheet; }
- (void)beginSheet:(NSWindow *)sheet completionHandler:(void (^)(NSInteger))handler
{ _sheet = sheet; _handler = [handler copy]; }
- (void)endSheet:(NSWindow *)sheet returnCode:(NSInteger)code
{
    if (_sheet != sheet) return;
    _sheet = nil;
    void (^handler)(NSInteger) = _handler;
    _handler = nil;
    if (handler != nil) handler(code);
}
@end

@interface BatchPrintPanel : NSObject
@property (nonatomic) NSPrintInfo *printInfo;
@property (nonatomic) NSUInteger runCount;
- (NSInteger)runModal;
@end
@implementation BatchPrintPanel
- (NSInteger)runModal { ++_runCount; return 0; }
@end

int main(void)
{
    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = NSCriticalAlertStyle;
    alert.showsHelp = YES;
    alert.showsSuppressionButton = YES;
    [alert setAttributedMessageText:[[NSAttributedString alloc] initWithString:@"Critical"]];
    NSButton *button = [alert addButtonWithTitle:@"Proceed"];
    assert(alert.window != nil && alert.icon != nil);
    assert(alert.buttons.count == 1 && button != nil);
    assert(alert.suppressionButton != nil);
    [alert setShowsHelp:NO];
    assert(alert.window != nil);

    BatchSheetHost *host = [[BatchSheetHost alloc]
        initWithContentRect:NSZeroRect styleMask:0 backing:2 defer:NO];
    __block NSInteger response = -1;
    [alert beginSheetModalForWindow:host
                  completionHandler:^(long long code) { response = code; }];
    assert(host.activeSheet == alert.window);
    [button performClick:nil];
    assert(response == NSAlertFirstButtonReturn && host.activeSheet == nil);

    NSPrintInfo *invalid = [[NSPrintInfo alloc] initWithDictionary:
        @{@"NSPrintLeftMargin": @(-4), @"NSPrintScalingFactor": @0}];
    assert(invalid.leftMargin == 72.0 && invalid.scalingFactor == 1.0);
    invalid.leftMargin = 24.0;
    assert(invalid.leftMargin == 24.0);

    NSPageLayout *layout = [NSPageLayout pageLayout];
    BatchSheetHost *pageHost = [[BatchSheetHost alloc]
        initWithContentRect:NSZeroRect styleMask:0 backing:2 defer:NO];
    NSWindow *pagePanel = [[NSWindow alloc] initWithContentRect:NSZeroRect
        styleMask:0 backing:2 defer:NO];
    [layout setAccessoryView:pagePanel];
    __block NSInteger pageResponse = -1;
    [layout beginSheetUsingPrintInfo:invalid onWindow:pageHost
                   completionHandler:^(NSInteger code) { pageResponse = code; }];
    assert(pageHost.activeSheet == pagePanel);
    [pageHost endSheet:pagePanel returnCode:1];
    assert(pageResponse == 1);
    [layout _clearPerPanelIvars];

    NSPrintOperation *operation = [NSPrintOperation printOperationWithView:
        [[NSView alloc] init] printInfo:invalid];
    BatchPrintPanel *printPanel = [[BatchPrintPanel alloc] init];
    operation.printPanel = (id)printPanel;
    assert(operation.runOperation == NO);
    assert(printPanel.runCount == 1);
    [operation cancelOperation];
    assert(operation.runOperation == NO);
    return 0;
}
