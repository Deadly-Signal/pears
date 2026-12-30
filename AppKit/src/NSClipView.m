// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>
#import <Foundation/NSValue.h>
#import <math.h>

static double NSClipViewFiniteNonnegative(double value)
{
    return isfinite(value) && value > 0.0 ? value : 0.0;
}
static NSRect NSClipViewRectFromEdges(NSRect rect, NSEdgeInsets insets)
{
    double left = NSClipViewFiniteNonnegative(insets.left);
    double right = NSClipViewFiniteNonnegative(insets.right);
    double top = NSClipViewFiniteNonnegative(insets.top);
    double bottom = NSClipViewFiniteNonnegative(insets.bottom);
    double width = fmax(0.0, rect.size.width - left - right);
    double height = fmax(0.0, rect.size.height - top - bottom);
    return NSMakeRect(rect.origin.x + left, rect.origin.y + bottom, width, height);
}

@implementation NSClipView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _docRect = NSMakeRect(0, 0, 0, 0);
        _contentSize = frame.size;
        _automaticallyAdjustsContentInsets = YES;
        _cvFlags.automaticallyCalculateContentSize = YES;
        _cvFlags.drawsBackground = YES;
    }
    return self;
}

- (NSView *)documentView { return _docView; }

- (void)setDocumentView:(NSView *)documentView
{
    if (_docView == documentView)
        return;
    // Hold the old child until the hierarchy has released its owning reference.
    __attribute__((objc_precise_lifetime)) NSView *oldDocumentView = _docView;
    if (oldDocumentView.superview == self)
        [oldDocumentView removeFromSuperview];
    _docView = documentView;
    if (documentView) {
        // addSubview: safely transfers a view from any previous parent.
        if (documentView.superview != self)
            [self addSubview:documentView];
        _docRect = documentView.frame;
        _oldDocFrame = documentView.frame;
        if (_cvFlags.automaticallyCalculateContentSize)
            _contentSize = documentView.bounds.size;
    } else {
        _docRect = NSMakeRect(0, 0, 0, 0);
        if (_cvFlags.automaticallyCalculateContentSize)
            _contentSize = NSMakeSize(0, 0);
    }
    (void)oldDocumentView;
    [self setBoundsOrigin:self.bounds.origin];
    [self setNeedsDisplay:YES];
}

- (NSRect)documentRect
{
    return _docView ? _docView.frame : _docRect;
}

- (NSRect)documentVisibleRect
{
    if (!_docView)
        return NSMakeRect(0, 0, 0, 0);
    NSRect documentVisible = NSClipViewRectFromEdges(self.bounds, _contentInsets);
    NSRect documentBounds = _docView.bounds;
    if (!_cvFlags.automaticallyCalculateContentSize)
        documentBounds.size = _contentSize;
    double minX = fmax(documentVisible.origin.x, documentBounds.origin.x);
    double minY = fmax(documentVisible.origin.y, documentBounds.origin.y);
    double maxX = fmin(NSMaxX(documentVisible), NSMaxX(documentBounds));
    double maxY = fmin(NSMaxY(documentVisible), NSMaxY(documentBounds));
    return NSMakeRect(minX, minY, fmax(0.0, maxX - minX),
                      fmax(0.0, maxY - minY));
}

- (NSEdgeInsets)contentInsets { return _contentInsets; }
- (void)setContentInsets:(NSEdgeInsets)insets
{
    _contentInsets.top = NSClipViewFiniteNonnegative(insets.top);
    _contentInsets.left = NSClipViewFiniteNonnegative(insets.left);
    _contentInsets.bottom = NSClipViewFiniteNonnegative(insets.bottom);
    _contentInsets.right = NSClipViewFiniteNonnegative(insets.right);
    [self setBoundsOrigin:self.bounds.origin];
    [self setNeedsDisplay:YES];
}

- (NSSize)contentSize
{
    if (_cvFlags.automaticallyCalculateContentSize && _docView != nil)
        return _docView.bounds.size;
    return _contentSize;
}
- (void)setContentSize:(NSSize)size
{
    _contentSize = NSMakeSize(NSClipViewFiniteNonnegative(size.width),
                              NSClipViewFiniteNonnegative(size.height));
    _cvFlags.automaticallyCalculateContentSize = NO;
    [self setBoundsOrigin:self.bounds.origin];
}

- (signed char)automaticallyAdjustsContentInsets
{
    return _automaticallyAdjustsContentInsets;
}
- (void)setAutomaticallyAdjustsContentInsets:(signed char)flag
{
    _automaticallyAdjustsContentInsets = flag != 0;
}
- (signed char)automaticallyCalculatesContentSize
{
    return _cvFlags.automaticallyCalculateContentSize;
}
- (void)setAutomaticallyCalculatesContentSize:(signed char)flag
{
    _cvFlags.automaticallyCalculateContentSize = flag != 0;
    if (flag && _docView)
        _contentSize = _docView.bounds.size;
    [self setBoundsOrigin:self.bounds.origin];
}
- (signed char)drawsBackground { return _cvFlags.drawsBackground; }
- (void)setDrawsBackground:(signed char)flag
{
    _cvFlags.drawsBackground = flag != 0;
}
- (signed char)copiesOnScroll { return !_cvFlags.noCopyOnScroll; }
- (void)setCopiesOnScroll:(signed char)flag
{
    _cvFlags.noCopyOnScroll = flag == 0;
}

- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)color
{
    _backgroundColor = color;
}
- (NSCursor *)documentCursor { return _cursor; }
- (void)setDocumentCursor:(NSCursor *)cursor
{
    _cursor = cursor;
}

- (void)setBoundsOrigin:(NSPoint)origin
{
    NSRect visible = [self bounds];
    NSRect documentBounds = _docView ? _docView.bounds :
        NSMakeRect(0.0, 0.0, _contentSize.width, _contentSize.height);
    if (_docView && !_cvFlags.automaticallyCalculateContentSize)
        documentBounds.size = _contentSize;
    if (!isfinite(origin.x))
        origin.x = visible.origin.x;
    if (!isfinite(origin.y))
        origin.y = visible.origin.y;
    // Bounds origin is the clip's un-inset origin. Keep the usable viewport
    // (after contentInsets) inside the document while allowing its trailing
    // edge to reach the document edge.
    double leftInset = NSClipViewFiniteNonnegative(_contentInsets.left);
    double rightInset = NSClipViewFiniteNonnegative(_contentInsets.right);
    double bottomInset = NSClipViewFiniteNonnegative(_contentInsets.bottom);
    double topInset = NSClipViewFiniteNonnegative(_contentInsets.top);
    double minX = documentBounds.origin.x - leftInset;
    double minY = documentBounds.origin.y - bottomInset;
    double maxX = fmax(minX, NSMaxX(documentBounds) -
                              visible.size.width + rightInset);
    double maxY = fmax(minY, NSMaxY(documentBounds) -
                              visible.size.height + topInset);
    if (!_cvFlags.dontConstrainScroll) {
        origin.x = fmin(maxX, fmax(minX, origin.x));
        origin.y = fmin(maxY, fmax(minY, origin.y));
    }
    if (origin.x == visible.origin.x && origin.y == visible.origin.y)
        return;
    [super setBoundsOrigin:origin];
}

- (void)setFrame:(NSRect)frame
{
    NSSize oldSize = self.frame.size;
    [super setFrame:frame];
    if (oldSize.width != frame.size.width || oldSize.height != frame.size.height)
        [self setBoundsOrigin:self.bounds.origin];
}

- (void)setBoundsSize:(NSSize)size
{
    [super setBoundsSize:size];
    [self setBoundsOrigin:self.bounds.origin];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self setBoundsOrigin:self.bounds.origin];
}

- (NSRect)bounds
{
    return [super bounds];
}

- (void)scrollToPoint:(NSPoint)point
{
    [self setBoundsOrigin:point];
    _cvFlags.reflectScroll = 1;
}

- (void)scrollWheel:(NSEvent *)event
{
    if (event == nil || event.type != NSEventTypeScrollWheel) {
        [super scrollWheel:event];
        return;
    }

    // Scroll phase and momentum state belong to NSScrollView. Keep the event
    // intact so the live-scroll notification bracket sees the same phase
    // sequence that arrived at the clip view.
    for (NSView *ancestor = self.superview; ancestor != nil;
         ancestor = ancestor.superview) {
        if ([ancestor isKindOfClass:[NSScrollView class]]) {
            [(NSScrollView *)ancestor scrollWheel:event];
            return;
        }
    }
    [super scrollWheel:event];
}

// TODO: implement Tahoe's document alignment, animation, overhang, autoscroll,
// backing-pixel alignment, scroll completion callbacks, and inset propagation.
// TODO: refresh document geometry when the document changes its frame/bounds.
@end
