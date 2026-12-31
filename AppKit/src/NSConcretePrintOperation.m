// SPDX-License-Identifier: MIT
#import <AppKit/NSConcretePrintOperation.h>

@implementation NSConcretePrintOperation
- (instancetype)_initWithView:(NSView *)view printInfo:(NSPrintInfo *)info
{
    self = [super init];
    if (self) { _view = view; _printInfo = info; _pageScaling = 1.0; _showsPrintPanel = 1; _showsProgressPanel = 1; }
    return self;
}
- (instancetype)_initWithView:(NSView *)view printInfo:(NSPrintInfo *)info epsNotPDF:(BOOL)eps bounds:(NSRect)bounds data:(id)data orPath:(NSString *)path
{
    self = [self _initWithView:view printInfo:info];
    if (self) { _copyingToEPSNotPDF = eps ? 1 : 0; _copyingBounds = bounds; _copyingData = data; _copyingPath = path; _isCopying = 1; }
    return self;
}
- (NSView *)view { return _view; }
- (NSPrintInfo *)printInfo { return _printInfo; }
- (void)setPrintInfo:(NSPrintInfo *)info { _printInfo = info; }
- (NSGraphicsContext *)context { return _graphicsContext; }
- (NSInteger)currentPage { return _currentPageNumber; }
- (NSRange)pageRange
{
    if (_lastPageNumber < _firstPageNumber || _firstPageNumber < 1) return NSMakeRange(0, 0);
    return NSMakeRange((NSUInteger)_firstPageNumber, (NSUInteger)(_lastPageNumber - _firstPageNumber + 1));
}
- (BOOL)runOperation
{
    if (_didRunToCompletion || !_view) return NO;
    _didRunToCompletion = 1;
    // TODO: Render view pages to a PDF context when the host graphics backend is available.
    return YES;
}
@end
