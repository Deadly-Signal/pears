// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintOperation.h>
#import <AppKit/NSPrintInfo.h>
#import <AppKit/NSView.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSInvocation.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSData.h>
#import <CoreGraphics/CGPDFContext.h>
#import <CoreGraphics/CGDataConsumer.h>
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
    id error;
    double progress;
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

static id PearsSharedProgressPanel(void)
{
    id progressPanel = NSClassFromString(@"NSProgressPanel");
    SEL shared = @selector(sharedProgressPanel);
    if ([progressPanel respondsToSelector:shared])
        progressPanel = ((id (*)(id, SEL))objc_msgSend)(progressPanel, shared);
    return progressPanel;
}

static void PearsDismissProgressPanel(void)
{
    id progressPanel = PearsSharedProgressPanel();
    SEL orderOut = @selector(orderOut:);
    if ([progressPanel respondsToSelector:orderOut])
        ((void (*)(id, SEL, id))objc_msgSend)(progressPanel, orderOut, nil);
}

static void PearsSetCurrentPrintOperation(NSPrintOperation *operation)
{
    objc_setAssociatedObject([NSThread currentThread],
                             &PearsCurrentPrintOperationKey, operation,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static id PearsInvokeObject0(id target, SEL selector)
{
    if (target == nil || ![target respondsToSelector:selector])
        return nil;
    return ((id (*)(id, SEL))objc_msgSend)(target, selector);
}

static NSData *PearsPDFDataForPageRange(NSData *source, NSRange range)
{
    if (![source isKindOfClass:[NSData class]] || source.length == 0 ||
        range.location == 0 || range.length == 0 ||
        range.location == NSNotFound ||
        range.length - 1 > NSUIntegerMax - range.location)
        return nil;
    Class documentClass = NSClassFromString(@"PDFDocument");
    if (documentClass == Nil || ![documentClass instancesRespondToSelector:
                                  @selector(initWithData:)] ||
        ![documentClass instancesRespondToSelector:@selector(pageCount)] ||
        ![documentClass instancesRespondToSelector:@selector(pageAtIndex:)] ||
        ![documentClass instancesRespondToSelector:@selector(insertPage:atIndex:)] ||
        ![documentClass instancesRespondToSelector:@selector(dataRepresentation)])
        return nil;

    id sourceDocument = ((id (*)(id, SEL, id))objc_msgSend)(
        [documentClass alloc], @selector(initWithData:), source);
    if (sourceDocument == nil)
        return nil;
    NSUInteger pageCount = ((NSUInteger (*)(id, SEL))objc_msgSend)(
        sourceDocument, @selector(pageCount));
    NSUInteger firstPage = range.location - 1;
    if (firstPage >= pageCount || range.length > pageCount - firstPage)
        return nil;

    id outputDocument = [[documentClass alloc] init];
    if (outputDocument == nil)
        return nil;
    for (NSUInteger offset = 0; offset < range.length; ++offset) {
        id page = ((id (*)(id, SEL, NSUInteger))objc_msgSend)(
            sourceDocument, @selector(pageAtIndex:), range.location - 1 + offset);
        if (page == nil)
            return nil;
        ((void (*)(id, SEL, id, NSUInteger))objc_msgSend)(
            outputDocument, @selector(insertPage:atIndex:), page, offset);
    }
    id result = ((id (*)(id, SEL))objc_msgSend)(
        outputDocument, @selector(dataRepresentation));
    return [result isKindOfClass:[NSData class]] ? result : nil;
}

static NSData *PearsRenderViewToPDF(NSPrintOperationState *state,
                                    NSRange range)
{
    if (range.length == 0 || range.length > (NSUInteger)NSIntegerMax)
        return nil;
    NSRect pageRect = [state->printInfo respondsToSelector:@selector(rectForPage)]
        ? ((NSRect (*)(id, SEL))objc_msgSend)(state->printInfo,
                                               @selector(rectForPage))
        : NSZeroRect;
    if (!(pageRect.size.width > 0.0) || !(pageRect.size.height > 0.0))
        return nil;
    CFMutableDataRef data = CFDataCreateMutable(kCFAllocatorDefault, 0);
    if (data == NULL)
        return nil;
    CGDataConsumerRef consumer = CGDataConsumerCreateWithCFData(data);
    if (consumer == NULL) {
        CFRelease(data);
        return nil;
    }
    CGRect mediaBox = CGRectMake(pageRect.origin.x, pageRect.origin.y,
                                 pageRect.size.width, pageRect.size.height);
    CGContextRef cgContext = CGPDFContextCreate(consumer, &mediaBox, NULL);
    CGDataConsumerRelease(consumer);
    if (cgContext == NULL) {
        CFRelease(data);
        return nil;
    }
    NSGraphicsContext *graphicsContext =
        [NSGraphicsContext graphicsContextWithCGContext:cgContext flipped:NO];
    state->context = graphicsContext;
    BOOL success = YES;
    @try {
        for (NSUInteger offset = 0; offset < range.length; ++offset) {
            if (state->cancelled) {
                success = NO;
                break;
            }
            NSInteger page = (NSInteger)(range.location + offset);
            state->currentPage = page;
            CGPDFContextBeginPage(cgContext, NULL);
            [NSGraphicsContext _pushGraphicsContext:graphicsContext];
            @try {
                SEL renderSelector = @selector(renderPrintPage:printInfo:);
                if ([state->view respondsToSelector:renderSelector]) {
                    success = ((BOOL (*)(id, SEL, NSInteger, id))objc_msgSend)(
                        state->view, renderSelector, page, state->printInfo);
                } else {
                    SEL displaySelector =
                        @selector(displayRectIgnoringOpacity:inContext:);
                    if ([state->view respondsToSelector:displaySelector])
                        ((void (*)(id, SEL, NSRect, id))objc_msgSend)(
                            state->view, displaySelector, pageRect, graphicsContext);
                    else
                        success = NO;
                }
            } @finally {
                (void)[NSGraphicsContext _popGraphicsContext];
                CGPDFContextEndPage(cgContext);
            }
            if (!success)
                break;
            state->progress = (double)(offset + 1);
            id progressPanel = PearsSharedProgressPanel();
            if ([progressPanel respondsToSelector:@selector(setDoubleValue:)])
                ((void (*)(id, SEL, double))objc_msgSend)(progressPanel,
                    @selector(setDoubleValue:), state->progress);
        }
    } @finally {
        CGPDFContextClose(cgContext);
        state->context = nil;
        CFRelease(cgContext);
    }
    NSData *result = success && !state->cancelled
        ? [(__bridge NSData *)data copy] : nil;
    CFRelease(data);
    return result;
}

static BOOL PearsDeliverRenderedJob(NSPrintOperation *operation,
                                    NSPrintOperationState *state)
{
    (void)operation;
    SEL customDelivery = @selector(deliverPrintOperation:);
    if ([state->view respondsToSelector:customDelivery])
        return ((BOOL (*)(id, SEL, id))objc_msgSend)(state->view,
                                                      customDelivery, operation);

    SEL pdfSelector = @selector(dataWithPDFInsideRect:);
    if (![state->view respondsToSelector:pdfSelector])
        return NO;
    NSRect pageRect = [state->printInfo respondsToSelector:@selector(rectForPage)]
        ? ((NSRect (*)(id, SEL))objc_msgSend)(state->printInfo,
                                               @selector(rectForPage))
        : NSZeroRect;
    NSData *pdfData = ((id (*)(id, SEL, NSRect))objc_msgSend)(
        state->view, pdfSelector, pageRect);
    if (![pdfData isKindOfClass:[NSData class]])
        return NO;
    NSUInteger requestedCount = state->pageRange.length;
    NSData *selectedPDF = PearsPDFDataForPageRange(pdfData, state->pageRange);
    if (selectedPDF != nil)
        pdfData = selectedPDF;
    else if (state->pageRange.location != 1 || requestedCount != 1)
        return NO;

    NSString *disposition = [state->printInfo respondsToSelector:@selector(jobDisposition)]
        ? ((id (*)(id, SEL))objc_msgSend)(state->printInfo, @selector(jobDisposition))
        : nil;
    NSDictionary *settings = [state->printInfo respondsToSelector:@selector(dictionary)]
        ? ((id (*)(id, SEL))objc_msgSend)(state->printInfo, @selector(dictionary))
        : nil;
    if ([disposition isEqualToString:@"NSPrintSaveJob"]) {
        id destination = [settings objectForKey:@"NSPrintSavePath"];
        NSURL *url = [destination isKindOfClass:[NSURL class]] ? destination : nil;
        if (url == nil && [destination isKindOfClass:[NSString class]])
            url = [NSURL fileURLWithPath:destination];
        SEL writeSelector = @selector(writeToURL:atomically:);
        if (url != nil && [pdfData respondsToSelector:writeSelector])
            return ((BOOL (*)(id, SEL, id, BOOL))objc_msgSend)(
                pdfData, writeSelector, url, YES);
        return NO;
    }

    id printer = [state->printInfo respondsToSelector:@selector(printer)]
        ? ((id (*)(id, SEL))objc_msgSend)(state->printInfo, @selector(printer))
        : nil;
    SEL spoolSelector = @selector(printData:);
    if ([printer respondsToSelector:spoolSelector]) {
        id result = ((id (*)(id, SEL, id))objc_msgSend)(printer, spoolSelector, pdfData);
        return result == nil ||
            (![result respondsToSelector:@selector(boolValue)] || [result boolValue]);
    }
    // Preview/spool backends may provide a more complete hook than NSPrinter.
    id backend = PearsInvokeObject0(NSClassFromString(@"NSPrintBackend"),
                                    @selector(sharedBackend));
    SEL submitSelector = @selector(submitPDFData:printInfo:jobTitle:);
    if ([backend respondsToSelector:submitSelector]) {
        id result = ((id (*)(id, SEL, id, id, id))objc_msgSend)(
            backend, submitSelector, pdfData, state->printInfo, state->jobTitle);
        return result == nil ||
            (![result respondsToSelector:@selector(boolValue)] || [result boolValue]);
    }
    return NO;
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
- (void)_setView:(NSView *)view printInfo:(NSPrintInfo *)info copying:(BOOL)copying {
    NSPrintOperationState *state = PearsPrintState(self, YES);
    state->view = view;
    state->copyingOperation = copying;
    [self setPrintInfo:info];
}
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
    state->error = nil;
    NSPrintOperation *previousOperation = PearsCurrentPrintOperation();
    PearsSetCurrentPrintOperation(self);
    BOOL progressPanelShown = NO;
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
        if (state->printInfo == nil)
            state->printInfo = [[NSPrintInfo sharedPrintInfo] copy];
        if (state->cancelled)
            return NO;

        // Prefer a view-provided page range; otherwise print its single
        // printable page. The range is kept in associated state to preserve
        // Tahoe's zero-ivar class layout.
        NSRange range = NSMakeRange(1, 1);
        SEL rangeSelector = @selector(knowsPageRange:);
        if ([state->view respondsToSelector:rangeSelector]) {
            NSMethodSignature *signature = [state->view methodSignatureForSelector:rangeSelector];
            if (signature != nil && [signature numberOfArguments] == 3) {
                NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
                [invocation setTarget:state->view];
                [invocation setSelector:rangeSelector];
                [invocation setArgument:&range atIndex:2];
                [invocation invoke];
                BOOL known = NO;
                [invocation getReturnValue:&known];
                if (!known || range.location == 0 || range.length == 0 ||
                    range.location == NSNotFound ||
                    range.location > (NSUInteger)NSIntegerMax ||
                    range.length - 1 > (NSUInteger)NSIntegerMax - range.location)
                    return NO;
            }
        }
        state->pageRange = range;
        state->progress = 0.0;
        if (state->showsProgressPanel) {
            id progressPanel = PearsSharedProgressPanel();
            if ([progressPanel respondsToSelector:@selector(setMaxValue:)])
                ((void (*)(id, SEL, double))objc_msgSend)(progressPanel,
                    @selector(setMaxValue:), (double)range.length);
            if ([progressPanel respondsToSelector:@selector(setDoubleValue:)])
                ((void (*)(id, SEL, double))objc_msgSend)(progressPanel,
                    @selector(setDoubleValue:), 0.0);
            if ([progressPanel respondsToSelector:@selector(makeKeyAndOrderFront:)]) {
                ((void (*)(id, SEL, id))objc_msgSend)(progressPanel,
                    @selector(makeKeyAndOrderFront:), nil);
                progressPanelShown = YES;
            }
        }
        NSData *renderedPDF = PearsRenderViewToPDF(state, range);
        if (renderedPDF == nil || state->cancelled) {
            if (!state->cancelled)
                state->error = @"A requested print page could not be rendered.";
            return NO;
        }
        // A view-specific delivery hook remains authoritative. For ordinary
        // views, pass the newly rendered multi-page PDF through the same
        // save/spool backend path without asking the view to render twice.
        NSData *sourcePDF = nil;
        SEL pdfSelector = @selector(dataWithPDFInsideRect:);
        if (![state->view respondsToSelector:@selector(deliverPrintOperation:)] &&
            [state->view respondsToSelector:pdfSelector]) {
            NSRect pageRect = [state->printInfo respondsToSelector:@selector(rectForPage)]
                ? ((NSRect (*)(id, SEL))objc_msgSend)(state->printInfo,
                                                       @selector(rectForPage))
                : NSZeroRect;
            sourcePDF = ((id (*)(id, SEL, NSRect))objc_msgSend)(
                state->view, pdfSelector, pageRect);
        }
        BOOL delivered;
        if ([state->view respondsToSelector:@selector(deliverPrintOperation:)]) {
            delivered = PearsDeliverRenderedJob(self, state);
        } else {
            // Prefer the per-page renderer output; the existing helper retains
            // the view-provided PDFKit page-range extraction behavior.
            if (sourcePDF != nil) {
                NSData *selectedPDF =
                    PearsPDFDataForPageRange(sourcePDF, state->pageRange);
                if (selectedPDF != nil)
                    renderedPDF = selectedPDF;
                else if (state->pageRange.location != 1 ||
                         state->pageRange.length != 1)
                    renderedPDF = nil;
            }
            NSString *disposition = [state->printInfo respondsToSelector:@selector(jobDisposition)]
                ? ((id (*)(id, SEL))objc_msgSend)(state->printInfo, @selector(jobDisposition))
                : nil;
            NSDictionary *settings = [state->printInfo respondsToSelector:@selector(dictionary)]
                ? ((id (*)(id, SEL))objc_msgSend)(state->printInfo, @selector(dictionary))
                : nil;
            if (renderedPDF == nil) {
                delivered = NO;
            } else if ([disposition isEqualToString:@"NSPrintSaveJob"]) {
                id destination = [settings objectForKey:@"NSPrintSavePath"];
                NSURL *url = [destination isKindOfClass:[NSURL class]] ? destination : nil;
                if (url == nil && [destination isKindOfClass:[NSString class]])
                    url = [NSURL fileURLWithPath:destination];
                delivered = url != nil &&
                    [renderedPDF writeToURL:url atomically:YES];
            } else {
                id printer = [state->printInfo respondsToSelector:@selector(printer)]
                    ? ((id (*)(id, SEL))objc_msgSend)(state->printInfo, @selector(printer))
                    : nil;
                id result = nil;
                BOOL hasDeliveryBackend = NO;
                if ([printer respondsToSelector:@selector(printData:)]) {
                    hasDeliveryBackend = YES;
                    result = ((id (*)(id, SEL, id))objc_msgSend)(
                        printer, @selector(printData:), renderedPDF);
                } else {
                    id backend = PearsInvokeObject0(NSClassFromString(@"NSPrintBackend"),
                                                    @selector(sharedBackend));
                    SEL submit = @selector(submitPDFData:printInfo:jobTitle:);
                    if ([backend respondsToSelector:submit]) {
                        hasDeliveryBackend = YES;
                        result = ((id (*)(id, SEL, id, id, id))objc_msgSend)(
                            backend, submit, renderedPDF, state->printInfo,
                            state->jobTitle);
                    }
                }
                delivered = hasDeliveryBackend && (result == nil ||
                    (![result respondsToSelector:@selector(boolValue)] ||
                     [result boolValue]));
            }
        }
        if (!delivered && !state->cancelled)
            state->error = @"The print job could not be delivered by an available backend.";
        return delivered;
    } @catch (id exception) {
        state->error = exception;
        // Panel/backend exceptions must not strand the thread-local operation.
        return NO;
    } @finally {
        // Rendering and delivery can throw after the panel is shown. Always
        // dismiss it, including cancellation and exceptional backend exits.
        if (progressPanelShown)
            PearsDismissProgressPanel();
        if (PearsCurrentPrintOperation() == self)
            PearsSetCurrentPrintOperation(previousOperation);
        state->running = NO;
    }
}
- (id)error { return PearsPrintState(self, YES)->error; }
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
