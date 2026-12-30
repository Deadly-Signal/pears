// SPDX-License-Identifier: MIT
#import <AppKit/NSPageLayout.h>
#import <AppKit/NSPrintInfo.h>
#import <AppKit/NSPrintOperation.h>
#import <AppKit/NSView.h>
#import <Foundation/NSNumber.h>
#import <assert.h>

int main(void)
{
    NSPrintInfo *info = [[NSPrintInfo alloc] init];
    info.paperName = @"A4";
    info.orientation = NSLandscapeOrientation;
    info.scalingFactor = 1.5;
    [info updateFromPMPageFormat];
    [info updateFromPMPrintSettings];
    NSPageLayout *pageLayout = [NSPageLayout pageLayout];
    [pageLayout beginSheetUsingPrintInfo:info onWindow:nil completionHandler:nil];
    [pageLayout readPrintInfo];
    assert(pageLayout.printInfo != info);
    pageLayout.printInfo.leftMargin = 24.0;
    [pageLayout writePrintInfo];
    assert(info.leftMargin == 24.0);

    NSView *view = [[NSView alloc] init];
    NSPrintOperation *operation = [NSPrintOperation printOperationWithView:view printInfo:info];
    assert(operation.view == view);
    assert(operation.printInfo != info);
    assert(operation.printInfo.orientation == NSLandscapeOrientation);
    [operation setPrintPanel:(id)nil];
    [operation cancelOperation];
    assert(![operation runOperation]);
    assert([NSPrintOperation currentOperation] == nil);
    return 0;
}
