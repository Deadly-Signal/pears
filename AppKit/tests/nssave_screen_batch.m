// SPDX-License-Identifier: MIT
// Batch checks for panel validation/filtering and screen coordinate behavior.
#import <AppKit/NSSavePanel.h>
#import <AppKit/NSOpenPanel.h>
#import <AppKit/NSScreen.h>
#import <Foundation/NSURL.h>

@interface BatchPanelDelegate : NSObject <NSOpenSavePanelDelegate>
@property BOOL accepts;
@property NSUInteger validations;
@end

@implementation BatchPanelDelegate
- (BOOL)panel:(NSSavePanel *)panel validateURL:(NSURL *)url error:(NSError **)error
{
    (void)panel;
    (void)url;
    (void)error;
    self.validations++;
    return self.accepts;
}
@end

int main(void)
{
    NSSavePanel *save = [NSSavePanel savePanel];
    save.allowedFileTypes = @[@"txt"];
    save.nameFieldStringValue = @"batch.txt";
    BatchPanelDelegate *delegate = [[BatchPanelDelegate alloc] init];
    save.delegate = delegate;
    [save ok:nil];
    if (save.panelCompleted || delegate.validations != 1)
        return 1;
    delegate.accepts = YES;
    [save ok:nil];
    if (!save.panelCompleted || delegate.validations != 2)
        return 2;

    NSOpenPanel *open = [NSOpenPanel openPanel];
    open.canChooseFiles = YES;
    open.canChooseDirectories = NO;
    open.finalURLs = @[[NSURL fileURLWithPath:@"/tmp/one"],
                       [NSURL fileURLWithPath:@"/tmp/two"]];
    if (open.URLs.count != 1)
        return 3;

    NSScreen *screen = [NSScreen mainScreen];
    if (screen == nil)
        return 4;
    NSRect rect = NSMakeRect(11.0, 19.0, 37.0, 23.0);
    if (!NSEqualRects([screen convertRectFromScreen:
            [screen convertRectToScreen:rect]], rect))
        return 5;
    return 0;
}
