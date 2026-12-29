// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#import <math.h>

static double NSClipViewFiniteNonnegative(double value)
{
    return isfinite(value) && value > 0.0 ? value : 0.0;
}
static char NSClipViewBoundsOriginKey;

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
    [_docView removeFromSuperview];
    _docView = documentView;
    if (documentView) {
        [self addSubview:documentView];
        _docRect = documentView.frame;
        _oldDocFrame = documentView.frame;
        if (_cvFlags.automaticallyCalculateContentSize)
            _contentSize = documentView.frame.size;
    } else {
        _docRect = NSMakeRect(0, 0, 0, 0);
        if (_cvFlags.automaticallyCalculateContentSize)
            _contentSize = NSMakeSize(0, 0);
    }
}

- (NSRect)documentRect
{
    return _docView ? _docView.frame : _docRect;
}

- (NSRect)documentVisibleRect
{
    NSRect bounds = self.bounds;
    if (!_docView)
        return NSMakeRect(0, 0, 0, 0);
    NSRect visible = NSClipViewRectFromEdges(
        NSMakeRect(0, 0, bounds.size.width, bounds.size.height), _contentInsets);
    visible.origin.x += bounds.origin.x;
    visible.origin.y += bounds.origin.y;
    return visible;
}

- (NSEdgeInsets)contentInsets { return _contentInsets; }
- (void)setContentInsets:(NSEdgeInsets)insets
{
    _contentInsets.top = NSClipViewFiniteNonnegative(insets.top);
    _contentInsets.left = NSClipViewFiniteNonnegative(insets.left);
    _contentInsets.bottom = NSClipViewFiniteNonnegative(insets.bottom);
    _contentInsets.right = NSClipViewFiniteNonnegative(insets.right);
}

- (NSSize)contentSize { return _contentSize; }
- (void)setContentSize:(NSSize)size
{
    _contentSize = NSMakeSize(NSClipViewFiniteNonnegative(size.width),
                              NSClipViewFiniteNonnegative(size.height));
    _cvFlags.automaticallyCalculateContentSize = NO;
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
        _contentSize = _docView.frame.size;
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
    double maxX = fmax(0.0, _contentSize.width - visible.size.width);
    double maxY = fmax(0.0, _contentSize.height - visible.size.height);
    if (!_cvFlags.dontConstrainScroll) {
        origin.x = fmin(maxX, fmax(0.0, origin.x));
        origin.y = fmin(maxY, fmax(0.0, origin.y));
    }
    objc_setAssociatedObject(self, &NSClipViewBoundsOriginKey,
                             [NSValue valueWithPoint:origin],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSRect)bounds
{
    NSRect bounds = [super bounds];
    NSValue *origin = objc_getAssociatedObject(self, &NSClipViewBoundsOriginKey);
    if (origin != nil)
        bounds.origin = origin.pointValue;
    return bounds;
}

- (void)scrollToPoint:(NSPoint)point
{
    [self setBoundsOrigin:point];
    _cvFlags.reflectScroll = 1;
}

// TODO: implement Tahoe's document alignment, animation, overhang, autoscroll,
// backing-pixel alignment, scroll completion callbacks, and inset propagation.
// TODO: refresh document geometry when the document changes its frame/bounds.
@end
