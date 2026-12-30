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
    [operation cancelOperation];
    assert(operation.runOperation == NO);
    // A pre-run cancellation is consumed by that attempt, not permanently
    // latched across future attempts.
    assert(operation.runOperation == NO);
    // A fresh operation is also not a concrete print implementation, and
    // must restore the thread-local current operation after returning.
    NSPrintOperation *freshOperation = [NSPrintOperation printOperationWithView:view];
    assert(freshOperation.runOperation == NO);
    assert([NSPrintOperation currentOperation] == nil);
    [freshOperation cancelOperation];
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
