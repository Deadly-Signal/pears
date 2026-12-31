// SPDX-License-Identifier: MIT
#import <AppKit/NSConcretePrintOperation.h>
#import <AppKit/NSPrintInfo.h>

@interface NSPrintOperation (PearsConcreteState)
- (void)_setView:(NSView *)view printInfo:(NSPrintInfo *)info copying:(BOOL)copying;
@end

@implementation NSConcretePrintOperation
- (instancetype)_initWithView:(NSView *)view printInfo:(NSPrintInfo *)info
{
    self = [super init];
    if (self) {
        _view = view;
        _printInfo = info != nil ? [info copy] : [[NSPrintInfo sharedPrintInfo] copy];
        _pageScaling = 1.0;
        _showsPrintPanel = 1;
        _showsProgressPanel = 1;
        [self _setView:_view printInfo:_printInfo copying:NO];
    }
    return self;
}
- (instancetype)_initWithView:(NSView *)view printInfo:(NSPrintInfo *)info epsNotPDF:(BOOL)eps bounds:(NSRect)bounds data:(id)data orPath:(NSString *)path
{
    self = [self _initWithView:view printInfo:info];
    if (self) {
        _copyingToEPSNotPDF = eps ? 1 : 0;
        _copyingBounds = bounds;
        _copyingData = data;
        _copyingPath = [path copy];
        _isCopying = 1;
        [self _setView:_view printInfo:_printInfo copying:YES];
        _showsPrintPanel = 0;
        [self setShowsPrintPanel:NO];
    }
    return self;
}
- (NSView *)view { return _view; }
- (NSPrintInfo *)printInfo { return _printInfo; }
- (void)setPrintInfo:(NSPrintInfo *)info {
    _printInfo = [info copy];
    [super setPrintInfo:_printInfo];
}
- (NSGraphicsContext *)context { return _graphicsContext; }
- (NSInteger)currentPage { return _currentPageNumber; }
- (NSRange)pageRange
{
    if (_lastPageNumber < _firstPageNumber || _firstPageNumber < 1) return NSMakeRange(0, 0);
    return NSMakeRange((NSUInteger)_firstPageNumber, (NSUInteger)(_lastPageNumber - _firstPageNumber + 1));
}
- (BOOL)runOperation
{
    if (_didRunToCompletion || _view == nil)
        return NO;
    [self _setView:_view printInfo:_printInfo copying:_isCopying != 0];
    [self setShowsPrintPanel:_showsPrintPanel != 0];
    [self setShowsProgressPanel:_showsProgressPanel != 0];
    BOOL result = [super runOperation];
    _graphicsContext = [super context];
    _currentPageNumber = [super currentPage];
    _didRunToCompletion = result;
    return result;
}
@end
