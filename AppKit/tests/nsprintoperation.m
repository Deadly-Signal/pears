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
    [NSPrintOperation setCurrentOperation:operation];
    assert([NSPrintOperation currentOperation] == operation);
    [NSPrintOperation setCurrentOperation:nil];
    return 0;
}
