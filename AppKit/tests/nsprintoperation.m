// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintOperation.h>
#import <AppKit/NSView.h>
#import <AppKit/NSPrintInfo.h>
#import <assert.h>

@interface PrintRangeView : NSView
- (BOOL)knowsPageRange:(NSRange *)range;
- (BOOL)renderPrintPage:(NSInteger)page printInfo:(NSPrintInfo *)info;
@end

@implementation PrintRangeView
- (BOOL)knowsPageRange:(NSRange *)range
{
    *range = NSMakeRange(3, 2);
    return YES;
}
- (BOOL)renderPrintPage:(NSInteger)page printInfo:(NSPrintInfo *)info
{
    (void)page;
    (void)info;
    @throw @"test render failure";
}
@end

int main(void) {
    NSView *view = [[NSView alloc] init];
    NSPrintInfo *info = nil;
    NSPrintOperation *operation = [NSPrintOperation printOperationWithView:view printInfo:info];
    assert(operation.view == view);
    assert(operation.printInfo == info);
    assert(operation.currentPage == 1);
    assert(operation.pageRange.location == 1);
    assert(operation.showsPrintPanel == YES);
    assert(operation.showsProgressPanel == YES);
    assert(operation.showPanels == YES);
    NSPrintInfo *configuredInfo = [[NSPrintInfo alloc] init];
    operation.printInfo = configuredInfo;
    assert(operation.printInfo != configuredInfo);
    assert(operation.printInfo.jobDisposition != nil);
    operation.showPanels = NO;
    assert(operation.showsPrintPanel == NO);
    assert(operation.showsProgressPanel == NO);
    assert(operation.showPanels == NO);
    operation.showsPrintPanel = YES;
    assert(operation.showPanels == YES);
    operation.showPanels = YES;
    operation.showsProgressPanel = NO;
    assert(operation.showsPrintPanel == YES);
    assert(operation.showsProgressPanel == NO);
    assert(operation.showPanels == YES);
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
    PrintRangeView *rangeView = [[PrintRangeView alloc] init];
    NSPrintOperation *throwingOperation =
        [NSPrintOperation printOperationWithView:rangeView];
    throwingOperation.showsPrintPanel = NO;
    throwingOperation.showsProgressPanel = NO;
    assert(throwingOperation.runOperation == NO);
    assert(throwingOperation.pageRange.location == 3);
    assert(throwingOperation.pageRange.length == 2);
    assert(throwingOperation.currentPage == 3);
    assert([throwingOperation.error isEqual:@"test render failure"]);
    assert([NSPrintOperation currentOperation] == nil);
    [NSPrintOperation setCurrentOperation:operation];
    assert([NSPrintOperation currentOperation] == operation);
    __weak NSPrintOperation *weakCurrentOperation = nil;
    @autoreleasepool {
        NSPrintOperation *retainedOperation = [[NSPrintOperation alloc] init];
        weakCurrentOperation = retainedOperation;
        [NSPrintOperation setCurrentOperation:retainedOperation];
        retainedOperation = nil;
    }
    assert(weakCurrentOperation != nil);
    assert([NSPrintOperation currentOperation] == weakCurrentOperation);
    [NSPrintOperation setCurrentOperation:nil];
    assert(weakCurrentOperation == nil);
    return 0;
}
