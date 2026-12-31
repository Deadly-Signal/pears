// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserColumnView.h>
#import <AppKit/NSBrowser.h>
#import <math.h>

@implementation _NSBrowserColumnView
- (void)initDefaults {
    _vScrollerUnmodifiedHeight = self.bounds.size.height;
}
- (void)_setMarkedWidth:(double)width {
    _markedWidth = MAX(0.0, width);
    _brcvFlags.hasMarkedWidth = 1;
}
- (void)_markWidth { [self _setMarkedWidth:self.frame.size.width]; }
- (void)_clearMarkedWidth { _brcvFlags.hasMarkedWidth = 0; _markedWidth = 0.0; }
- (BOOL)_markedWidthDiffersFromCurrentWidth {
    return _brcvFlags.hasMarkedWidth && fabs(_markedWidth - self.frame.size.width) > 0.5;
}
- (void)setIsEmptyColumn:(BOOL)empty { _brcvFlags.isEmptyColumn = empty ? 1U : 0U; }
- (BOOL)shouldAllowUserColumnResizing { return YES; }
- (void)_setDrawsColumnDividerLine:(BOOL)draws { _brcvFlags.drawsColumnDividerLine = draws ? 1U : 0U; }
- (BOOL)_drawsColumnDividerLine { return _brcvFlags.drawsColumnDividerLine != 0; }
- (NSRect)columnResizeButtonRect {
    return NSMakeRect(MAX(0.0, NSWidth(self.bounds) - 8.0), 0.0, 8.0, NSHeight(self.bounds));
}
- (void)tile {
    if (_brcvFlags.tileDisabled) return;
    [super tile];
    _vScrollerUnmodifiedHeight = self.contentView.bounds.size.height;
}
- (void)layout { [super layout]; }
- (void)setScrollerStyle:(NSScrollerStyle)style { [super setScrollerStyle:style]; [self tile]; }
- (BOOL)preservesContentDuringLiveResize { return YES; }
- (BOOL)wantsUpdateLayer { return YES; }
- (void)updateLayer { }
- (void)drawRect:(NSRect)rect { [super drawRect:rect]; }
- (void)mouseDown:(NSEvent *)event { [super mouseDown:event]; }
- (void)scrollWheel:(NSEvent *)event { [super scrollWheel:event]; }
- (void)resetCursorRects { [super resetCursorRects]; }
- (NSBrowser *)_enclosingBrowserView {
    for (NSView *view = self; view != nil; view = view.superview)
        if ([view isKindOfClass:NSClassFromString(@"NSBrowser")]) return (NSBrowser *)view;
    return nil;
}
// Resize tracking and animated column transitions require browser-owned state;
// keep the resize hit region queryable without claiming an interaction here.
@end
