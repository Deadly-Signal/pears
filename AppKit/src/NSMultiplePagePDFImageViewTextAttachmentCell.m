// SPDX-License-Identifier: MIT
#import <AppKit/NSViewTextAttachmentCell.h>

@implementation NSMultiplePagePDFImageViewTextAttachmentCell
- (NSRect)cellFrameForTextContainer:(NSTextContainer *)container proposedLineFragment:(NSRect)fragment glyphPosition:(NSPoint)position characterIndex:(NSUInteger)index
{
    (void)container;
    (void)position;
    (void)index;
    return fragment;
}
- (NSSize)cellSize
{
    NSSize size = [super cellSize];
    return NSMakeSize(size.width, size.height);
}
- (NSView *)viewWithFrame:(NSRect)frame forView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    (void)index;
    (void)manager;
    NSView *pdfView = [[NSView alloc] initWithFrame:frame];
    if (view != nil)
        [pdfView setAutoresizingMask:[view autoresizingMask]];
    return pdfView;
}
- (void)addView:(NSView *)attachmentView frame:(NSRect)frame toView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    [super addView:attachmentView frame:frame toView:view characterIndex:index layoutManager:manager];
}
- (void)adjustView:(NSView *)attachmentView frame:(NSRect)frame forView:(NSView *)view characterIndex:(NSUInteger)index layoutManager:(NSLayoutManager *)manager
{
    [super adjustView:attachmentView frame:frame forView:view characterIndex:index layoutManager:manager];
}
@end
