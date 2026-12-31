// SPDX-License-Identifier: MIT
// Exercise NSSavePanel presentation, completion, cancellation, and reuse.
#import <AppKit/NSSavePanel.h>
#import <AppKit/NSOpenPanel.h>
#import <Foundation/NSURL.h>

@interface PanelServiceWindow : NSObject
@property (nonatomic, copy) void (^sheetCompletion)(NSInteger);
@property BOOL ended;
@property NSInteger endCode;
- (void)beginSheet:(id)sheet completionHandler:(void (^)(NSInteger))handler;
- (void)endSheet:(id)sheet returnCode:(NSInteger)code;
@end

@implementation PanelServiceWindow
- (void)beginSheet:(id)sheet completionHandler:(void (^)(NSInteger))handler
{
    (void)sheet;
    self.sheetCompletion = handler;
}
- (void)endSheet:(id)sheet returnCode:(NSInteger)code
{
    (void)sheet;
    self.ended = YES;
    self.endCode = code;
}
@end

int main(void)
{
    NSSavePanel *panel = [NSSavePanel savePanel];
    PanelServiceWindow *window = [[PanelServiceWindow alloc] init];
    __block NSInteger completionCount = 0;
    __block NSInteger completionCode = -1;
    [panel beginSheetModalForWindow:window completionHandler:^(NSInteger code) {
        completionCount++;
        completionCode = code;
    }];
    if (panel.runMode != 2 || window.sheetCompletion == nil ||
        panel.panelCompleted)
        return 1;
    panel.nameFieldStringValue = @"final.txt";
    [panel ok:nil];
    if (!panel.panelCompleted || !window.ended || window.endCode != 1 ||
        completionCount != 1 || completionCode != 1 ||
        ![panel.URL.lastPathComponent isEqualToString:@"final.txt"])
        return 2;
    [panel cancel:nil];
    if (completionCount != 1)
        return 3;

    window.ended = NO;
    [panel beginSheetModalForWindow:window completionHandler:^(NSInteger code) {
        completionCount++;
        completionCode = code;
    }];
    [panel cancel:nil];
    if (!window.ended || window.endCode != 0 || completionCount != 2 ||
        completionCode != 0 || panel.URL != nil)
        return 4;

    NSOpenPanel *open = [NSOpenPanel openPanel];
    open.finalURLs = @[[NSURL fileURLWithPath:@"/etc/hosts"],
                       [NSURL fileURLWithPath:@"/etc/passwd"]];
    open.allowsMultipleSelection = NO;
    if (open.URLs.count != 1 ||
        ![open.filenames.firstObject isEqualToString:@"hosts"])
        return 5;
    return 0;
}
