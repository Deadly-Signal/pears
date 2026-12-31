// SPDX-License-Identifier: MIT
#import <AppKit/NSAlert.h>
#import <AppKit/NSPageLayout.h>
#import <AppKit/NSPrintInfo.h>
#import <AppKit/NSPrintOperation.h>
#import <AppKit/NSButton.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <assert.h>

int main(void)
{
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Print setup";
    alert.informativeText = @"Choose a paper size.";
    alert.showsSuppressionButton = 1;
    assert([alert addButtonWithTitle:@"Print"] != nil);
    assert([alert addButtonWithTitle:@"Cancel"] != nil);
    [alert layout];
    assert(alert.window != nil);
    assert(alert.buttons.count == 2);
    assert(alert.suppressionButton != nil);
    assert(alert.messageText.length != 0);

    NSPrintInfo *info = [[NSPrintInfo alloc] init];
    info.paperName = @"A4";
    NSPageLayout *layout = [NSPageLayout pageLayout];
    [layout _setOriginalPrintInfo:info];
    [layout readPrintInfo];
    assert(layout.printInfo != info);
    layout.printInfo.orientation = NSLandscapeOrientation;
    [layout writePrintInfo];
    assert(info.orientation == NSLandscapeOrientation);
    assert(info.paperSize.width > 0.0);

    NSPrintOperation *operation =
        [NSPrintOperation printOperationWithView:nil printInfo:info];
    assert(operation.printInfo != info);
    assert(operation.showsPrintPanel);
    operation.showPanels = NO;
    assert(!operation.showsPrintPanel && !operation.showsProgressPanel);
    return 0;
}
