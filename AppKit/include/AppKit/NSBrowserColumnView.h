// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollView.h>
@class NSBrowser, NSImageView, CALayer;

@interface _NSBrowserColumnView : NSScrollView {
@private
    NSImageView *_imageViewForAnimationOptimization;
    NSBrowser *_tmpStashedBrowserView;
    double _markedWidth;
    struct { unsigned int isEmptyColumn:1; unsigned int hasMarkedWidth:1; unsigned int tileDisabled:1; unsigned int drawsColumnDividerLine:1; unsigned int reserved:28; } _brcvFlags;
    double _vScrollerUnmodifiedHeight;
    id _scrollHandler;
    NSView *_scrollTrackBottomContainerView;
    CALayer *_scrollTrackBottomLayer;
    CALayer *_scrollTrackBottomGrabberLeft;
    CALayer *_scrollTrackBottomGrabberRight;
}
- (void)_setMarkedWidth:(double)width;
- (void)_markWidth;
- (void)_clearMarkedWidth;
- (BOOL)_markedWidthDiffersFromCurrentWidth;
- (void)setIsEmptyColumn:(BOOL)empty;
- (BOOL)shouldAllowUserColumnResizing;
- (void)_setDrawsColumnDividerLine:(BOOL)draws;
- (BOOL)_drawsColumnDividerLine;
- (NSRect)columnResizeButtonRect;
@end
