// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollView.h>
#import <AppKit/NSClipView.h>
#import <math.h>

@implementation NSScrollView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        NSClipView *contentView = [[NSClipView alloc] initWithFrame:self.bounds];
        [self setContentView:contentView];
    }
    return self;
}

- (NSClipView *)contentView { return _contentView; }
- (void)setContentView:(NSClipView *)contentView
{
    if (_contentView == contentView)
        return;
    [_contentView removeFromSuperview];
    _contentView = contentView;
    if (contentView != nil) {
        contentView.frame = self.bounds;
        [self addSubview:contentView];
    }
    [self setNeedsDisplay:YES];
}

- (NSView *)documentView { return _contentView.documentView; }
- (void)setDocumentView:(NSView *)documentView
{
    [_contentView setDocumentView:documentView];
    [self setNeedsDisplay:YES];
}
- (BOOL)hasVerticalScroller { return _sFlags.vScrollerRequired; }
- (void)setHasVerticalScroller:(BOOL)flag { _sFlags.vScrollerRequired = flag != NO; }
- (BOOL)hasHorizontalScroller { return _sFlags.hScrollerRequired; }
- (void)setHasHorizontalScroller:(BOOL)flag { _sFlags.hScrollerRequired = flag != NO; }
- (BOOL)autohidesScrollers { return _sFlags.autohidesScrollers; }
- (void)setAutohidesScrollers:(BOOL)flag { _sFlags.autohidesScrollers = flag != NO; }
- (NSBorderType)borderType { return (NSBorderType)_sFlags.borderType; }
- (void)setBorderType:(NSBorderType)borderType
{
    if (borderType <= NSGrooveBorder)
        _sFlags.borderType = (unsigned int)borderType;
}

- (NSRect)documentVisibleRect
{
    return _contentView.documentVisibleRect;
}

- (void)scrollClipView:(NSClipView *)clipView toPoint:(NSPoint)point
{
    if (clipView != _contentView)
        return;
    [clipView scrollToPoint:point];
}

- (void)scrollWheel:(NSEvent *)event
{
    if (event == nil || event.type != NSEventTypeScrollWheel || _contentView == nil)
        return;
    NSPoint origin = _contentView.bounds.origin;
    double deltaX = event.scrollingDeltaX;
    double deltaY = event.scrollingDeltaY;
    if (!isfinite(deltaX) || !isfinite(deltaY) ||
        !isfinite(origin.x + deltaX) || !isfinite(origin.y + deltaY))
        return;
    [self scrollClipView:_contentView
                 toPoint:NSMakePoint(origin.x + deltaX, origin.y + deltaY)];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    if (_contentView != nil)
        _contentView.frame = self.bounds;
}

@end
