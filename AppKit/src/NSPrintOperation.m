// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintOperation.h>
#import <AppKit/NSPrintInfo.h>
#import <AppKit/NSView.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSInvocation.h>
#import <AppKit/NSWindow.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <string.h>

@interface NSPrintOperationState : NSObject {
@public
    NSView *view;
    NSPrintInfo *printInfo;
    NSString *jobTitle;
    NSPrintPanel *printPanel;
    NSPDFPanel *PDFPanel;
    NSGraphicsContext *context;
    NSRange pageRange;
    NSInteger currentPage;
    NSInteger pageOrder;
    BOOL showsPrintPanel;
    BOOL showsProgressPanel;
    BOOL canSpawnSeparateThread;
    BOOL copyingOperation;
    BOOL running;
    BOOL cancelled;
    id modalWindow;
    id modalDelegate;
    SEL modalSelector;
    void *modalContextInfo;
}
@end
@implementation NSPrintOperationState
@end

static char PearsPrintOperationStateKey;
static char PearsCurrentPrintOperationKey;

static NSPrintOperation *PearsCurrentPrintOperation(void)
{
    return objc_getAssociatedObject([NSThread currentThread],
                                    &PearsCurrentPrintOperationKey);
}

static void PearsSetCurrentPrintOperation(NSPrintOperation *operation)
{
    objc_setAssociatedObject([NSThread currentThread],
                             &PearsCurrentPrintOperationKey, operation,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static NSPrintOperationState *PearsPrintState(NSPrintOperation *operation,
                                               BOOL create)
{
    NSPrintOperationState *state =
        objc_getAssociatedObject(operation, &PearsPrintOperationStateKey);
    if (state == nil && create) {
        state = [[NSPrintOperationState alloc] init];
        state->pageRange = NSMakeRange(1, 0);
        state->currentPage = 1;
        state->showsPrintPanel = YES;
        state->showsProgressPanel = YES;
        objc_setAssociatedObject(operation, &PearsPrintOperationStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSPrintOperation
+ (instancetype)currentOperation { return PearsCurrentPrintOperation(); }
+ (void)setCurrentOperation:(NSPrintOperation *)operation {
    PearsSetCurrentPrintOperation(operation);
}
+ (instancetype)printOperationWithView:(NSView *)view {
    return [self printOperationWithView:view printInfo:nil];
}
+ (instancetype)printOperationWithView:(NSView *)view printInfo:(NSPrintInfo *)info {
    NSPrintOperation *operation = [[self alloc] init];
    NSPrintOperationState *state = PearsPrintState(operation, YES);
    state->view = view;
    [operation setPrintInfo:info];
    return operation;
}
- (NSView *)view { return PearsPrintState(self, YES)->view; }
- (NSPrintInfo *)printInfo { return PearsPrintState(self, YES)->printInfo; }
- (void)setPrintInfo:(NSPrintInfo *)info {
    // NSPrintOperation exposes printInfo as a copy property. Keep the
    // associated state independent of later mutations to the caller's object.
    NSPrintOperationState *state = PearsPrintState(self, YES);
    state->printInfo = [(id)info copy];
    if ([state->printInfo respondsToSelector:@selector(setUpPrintOperationDefaultValues)])
        ((void (*)(id, SEL))objc_msgSend)(state->printInfo,
                                          @selector(setUpPrintOperationDefaultValues));
}
- (NSGraphicsContext *)context { return PearsPrintState(self, YES)->context; }
- (NSRange)pageRange { return PearsPrintState(self, YES)->pageRange; }
- (NSInteger)currentPage { return PearsPrintState(self, YES)->currentPage; }
- (NSString *)jobTitle { return PearsPrintState(self, YES)->jobTitle; }
- (void)setJobTitle:(NSString *)title {
    PearsPrintState(self, YES)->jobTitle = [title copy];
}
- (BOOL)showsPrintPanel { return PearsPrintState(self, YES)->showsPrintPanel; }
- (void)setShowsPrintPanel:(BOOL)value { PearsPrintState(self, YES)->showsPrintPanel = value; }
- (BOOL)showsProgressPanel { return PearsPrintState(self, YES)->showsProgressPanel; }
- (void)setShowsProgressPanel:(BOOL)value { PearsPrintState(self, YES)->showsProgressPanel = value; }
- (BOOL)showPanels {
    NSPrintOperationState *state = PearsPrintState(self, YES);
    return state->showsPrintPanel || state->showsProgressPanel;
}
- (void)setShowPanels:(BOOL)value {
    NSPrintOperationState *state = PearsPrintState(self, YES);
    state->showsPrintPanel = value;
    state->showsProgressPanel = value;
}
- (NSPrintPanel *)printPanel { return PearsPrintState(self, YES)->printPanel; }
- (void)setPrintPanel:(NSPrintPanel *)panel {
    PearsPrintState(self, YES)->printPanel = panel;
    NSPrintOperationState *state = PearsPrintState(self, YES);
    if (panel != nil && state->printInfo != nil &&
        [(id)panel respondsToSelector:@selector(setPrintInfo:)])
        ((void (*)(id, SEL, id))objc_msgSend)(panel, @selector(setPrintInfo:), state->printInfo);
}
- (NSPDFPanel *)PDFPanel { return PearsPrintState(self, YES)->PDFPanel; }
- (void)setPDFPanel:(NSPDFPanel *)panel {
    PearsPrintState(self, YES)->PDFPanel = panel;
}
- (BOOL)canSpawnSeparateThread { return PearsPrintState(self, YES)->canSpawnSeparateThread; }
- (void)setCanSpawnSeparateThread:(BOOL)value { PearsPrintState(self, YES)->canSpawnSeparateThread = value; }
- (NSInteger)pageOrder { return PearsPrintState(self, YES)->pageOrder; }
- (void)setPageOrder:(NSInteger)value { PearsPrintState(self, YES)->pageOrder = value; }
- (BOOL)isCopyingOperation { return PearsPrintState(self, YES)->copyingOperation; }
- (void)cancelOperation {
    NSPrintOperationState *state = PearsPrintState(self, YES);
    // Cancellation is sticky until the next run, including a request issued
    // just before the operation starts.
    state->cancelled = YES;
}
- (void)_setPageRange:(NSRange)range currentPage:(NSInteger)page
{
    NSPrintOperationState *state = PearsPrintState(self, YES);
    state->pageRange = range;
    state->currentPage = page;
}
- (BOOL)runOperation {
    NSPrintOperationState *state = PearsPrintState(self, YES);
    if (state->running)
        return NO;

    // A cancellation requested before entry consumes this attempt. Clear it
    // here so a later, explicit retry has an independent lifecycle.
    if (state->cancelled) {
        state->cancelled = NO;
        return NO;
    }

    state->running = YES;
    state->cancelled = NO;
    NSPrintOperation *previousOperation = PearsCurrentPrintOperation();
    PearsSetCurrentPrintOperation(self);
    @try {
        if (state->view == nil || state->cancelled)
            return NO;
        if (state->showsPrintPanel && state->printPanel != nil) {
            SEL setInfo = @selector(setPrintInfo:);
            if ([(id)state->printPanel respondsToSelector:setInfo])
                ((void (*)(id, SEL, id))objc_msgSend)(state->printPanel, setInfo, state->printInfo);
            SEL runModal = @selector(runModal);
            if ([(id)state->printPanel respondsToSelector:runModal] &&
                ((NSInteger (*)(id, SEL))objc_msgSend)(state->printPanel, runModal) != 1)
                return NO;
            if (state->cancelled)
                return NO;
        }
        // TODO: Add the concrete renderer, progress panel, and delivery backend.
        // The base implementation has no renderer or delivery backend. Panels
        // can configure a job, but only a concrete operation can complete it.
        return NO;
    } @catch (id exception) {
        (void)exception;
        // Panel/backend exceptions must not strand the thread-local operation.
        return NO;
    } @finally {
        if (PearsCurrentPrintOperation() == self)
            PearsSetCurrentPrintOperation(previousOperation);
        state->running = NO;
    }
}
- (void)runOperationModalForWindow:(id)window delegate:(id)delegate
                   didRunSelector:(SEL)selector contextInfo:(void *)contextInfo
{
    NSPrintOperationState *state = PearsPrintState(self, YES);
    state->modalWindow = window;
    state->modalDelegate = delegate;
    state->modalSelector = selector;
    state->modalContextInfo = contextInfo;
    BOOL result = [self runOperation];
    id callbackTarget = state->modalDelegate;
    SEL callback = state->modalSelector;
    void *callbackInfo = state->modalContextInfo;
    state->modalWindow = nil;
    state->modalDelegate = nil;
    state->modalSelector = NULL;
    state->modalContextInfo = NULL;
    if (callbackTarget != nil && callback != NULL &&
        [callbackTarget respondsToSelector:callback]) {
        NSMethodSignature *signature = [callbackTarget methodSignatureForSelector:callback];
        if (signature != nil && [signature numberOfArguments] == 4 &&
            strcmp([signature methodReturnType], @encode(void)) == 0 &&
            strcmp([signature getArgumentTypeAtIndex:2], @encode(NSInteger)) == 0 &&
            strcmp([signature getArgumentTypeAtIndex:3], @encode(void *)) == 0) {
            NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
            [invocation setTarget:callbackTarget];
            [invocation setSelector:callback];
            NSInteger resultCode = result ? 1 : 0;
            [invocation setArgument:&resultCode atIndex:2];
            [invocation setArgument:&callbackInfo atIndex:3];
            [invocation invoke];
        }
    }
}
@end
