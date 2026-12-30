// SPDX-License-Identifier: MIT
// Check alert response delivery and reusable sheet presentation lifecycle.
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>

@interface AlertLifecycleHost : NSWindow
@property (nonatomic, readonly) NSWindow *activeSheet;
- (void)beginSheet:(NSWindow *)sheet completionHandler:(void (^)(NSInteger))handler;
- (void)endSheet:(NSWindow *)sheet returnCode:(NSInteger)returnCode;
@end

@implementation AlertLifecycleHost {
    NSWindow *_activeSheet;
    void (^_completion)(NSInteger);
}
- (NSWindow *)activeSheet { return _activeSheet; }
- (void)beginSheet:(NSWindow *)sheet completionHandler:(void (^)(NSInteger))handler
{
    _activeSheet = sheet;
    _completion = [handler copy];
}
- (void)endSheet:(NSWindow *)sheet returnCode:(NSInteger)returnCode
{
    if (_activeSheet != sheet)
        return;
    _activeSheet = nil;
    void (^completion)(NSInteger) = _completion;
    _completion = nil;
    if (completion != nil)
        completion(returnCode);
}
@end

int main(void)
{
    AlertLifecycleHost *host = [[AlertLifecycleHost alloc]
        initWithContentRect:NSZeroRect styleMask:0 backing:2 defer:NO];
    NSAlert *alert = [[NSAlert alloc] init];
    NSButton *accept = [alert addButtonWithTitle:@"Accept"];
    [alert addButtonWithTitle:@"Cancel"];
    __block NSInteger delivered = -1;

    [alert beginSheetModalForWindow:host
                  completionHandler:^(long long response) { delivered = response; }];
    BOOL attached = host.activeSheet == alert.window;
    [accept performClick:nil];
    BOOL completedOnce = delivered == NSAlertFirstButtonReturn &&
        host.activeSheet == nil;

    delivered = -1;
    [alert beginSheetModalForWindow:host
                  completionHandler:^(long long response) { delivered = response; }];
    BOOL reused = host.activeSheet == alert.window;
    [(NSButton *)[alert.buttons objectAtIndex:1] performClick:nil];

    return attached && completedOnce && reused &&
        delivered == NSAlertSecondButtonReturn ? 0 : 1;
}
