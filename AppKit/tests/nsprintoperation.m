// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintOperation.h>
#import <AppKit/NSView.h>
#import <assert.h>

int main(void) {
    NSView *view = [[NSView alloc] init];
    NSPrintInfo *info = nil;
    NSPrintOperation *operation = [NSPrintOperation printOperationWithView:view printInfo:info];
    assert(operation.view == view);
    assert(operation.printInfo == info);
    assert(operation.currentPage == 1);
    assert(operation.pageRange.location == 1);
    assert(operation.runOperation == NO);
    [operation cancelOperation];
    assert(operation.runOperation == NO);
    assert([NSPrintOperation currentOperation] == nil);
    NSPrintOperation *invalidOperation = [NSPrintOperation printOperationWithView:nil];
    assert(invalidOperation.runOperation == NO);
    assert([NSPrintOperation currentOperation] == nil);
    [NSPrintOperation setCurrentOperation:operation];
    assert([NSPrintOperation currentOperation] == operation);
    [NSPrintOperation setCurrentOperation:nil];
    return 0;
}
