// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSPrintOperation.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSData.h>

@interface NSConcretePrintOperation : NSPrintOperation {
@private
    NSGraphicsContext *_graphicsContext;
    id _graphicsContextCompletionGroup;
    long long _pageOrder;
    NSPrintPanel *_printPanel;
    id _accessoryView, _thumbnailView;
    void *jobVars;
    NSView *_view;
    NSPrintInfo *_printInfo;
    NSRect _copyingBounds;
    signed char _copyingToEPSNotPDF;
    NSMutableData *_copyingData;
    NSString *_copyingPath, *_jobStyleHint, *_jobTitle;
    id _progressPanel;
    NSPDFPanel *_pdfPanel;
    void *_modalContextInfo;
    id _printEventRetrofitInfo;
    long long _firstPageNumber, _lastPageNumber;
    double _pageScaling;
    long long _firstJobPageNumber, _lastJobPageNumber, _firstRenderPageNumber, _lastRenderPageNumber, _currentPageNumber;
    NSRect _currentPageBounds;
    long long _renderQuality;
    signed char canSpawnSeparateThread, _showsPrintPanel, _showsProgressPanel, _isCopying, _didRunToCompletion, _paginationIsValid, _viewKnowsPages, _jobPageNumbersAreValid, _isLockingFocus, _isRenderingBorder, _wasCancelledByUser, _didAddSaveURL, _isResponsibleForFileCoordination, _allowDeferredPrintSpooling;
}
- (instancetype)_initWithView:(NSView *)view printInfo:(NSPrintInfo *)info;
- (instancetype)_initWithView:(NSView *)view printInfo:(NSPrintInfo *)info epsNotPDF:(BOOL)eps bounds:(NSRect)bounds data:(id)data orPath:(NSString *)path;
- (BOOL)runOperation;
- (NSView *)view;
- (NSPrintInfo *)printInfo;
- (void)setPrintInfo:(NSPrintInfo *)info;
- (NSGraphicsContext *)context;
- (NSInteger)currentPage;
- (NSRange)pageRange;
@end
