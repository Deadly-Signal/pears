// SPDX-License-Identifier: MIT
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#include "window/view_coordinates.h"
#include <math.h>

static char PearsViewHiddenKey;
static char PearsViewAutoresizingMaskKey;

@interface NSView (PearsConversionPrivate)
- (NSView *)pearsRootView;
- (BOOL)pearsConvertPointToWindow:(NSPoint)point result:(NSPoint *)result;
- (BOOL)pearsConvertPointFromWindow:(NSPoint)point result:(NSPoint *)result;
@end

@implementation NSView

- (instancetype)init
{
    return [self initWithFrame:NSMakeRect(0, 0, 0, 0)];
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super init];
    if (self != nil) {
        _frame = frame;
        _bounds = NSMakeRect(0, 0, frame.size.width, frame.size.height);
    }
    return self;
}

- (NSRect)frame { return _frame; }
- (NSRect)bounds { return _bounds; }
- (void)setBounds:(NSRect)bounds
{
    if (!isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) ||
        !isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
        bounds.size.width < 0.0 || bounds.size.height < 0.0)
        return;
    if (_bounds.origin.x == bounds.origin.x && _bounds.origin.y == bounds.origin.y &&
        _bounds.size.width == bounds.size.width && _bounds.size.height == bounds.size.height)
        return;
    _bounds = bounds;
    [self setNeedsDisplay:YES];
}
- (void)setBoundsOrigin:(NSPoint)origin
{
    if (!isfinite(origin.x) || !isfinite(origin.y))
        return;
    NSRect bounds = _bounds;
    bounds.origin = origin;
    [self setBounds:bounds];
}
- (void)setBoundsSize:(NSSize)size
{
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width < 0.0 || size.height < 0.0)
        return;
    NSRect bounds = _bounds;
    bounds.size = size;
    [self setBounds:bounds];
}
- (void)setFrame:(NSRect)frame
{
    if (!isfinite(frame.origin.x) || !isfinite(frame.origin.y) ||
        !isfinite(frame.size.width) || !isfinite(frame.size.height) ||
        frame.size.width < 0.0 || frame.size.height < 0.0)
        return;
    NSRect oldFrame = _frame;
    if (oldFrame.origin.x == frame.origin.x && oldFrame.origin.y == frame.origin.y &&
        oldFrame.size.width == frame.size.width && oldFrame.size.height == frame.size.height)
        return;
    _frame = frame;
    if (_bounds.size.width == oldFrame.size.width)
        _bounds.size.width = frame.size.width;
    if (_bounds.size.height == oldFrame.size.height)
        _bounds.size.height = frame.size.height;
    // The window renderer repaints the full content tree, clearing the old
    // frame before drawing the view at its new geometry.
    [self setNeedsDisplay:YES];
}
- (void)setFrameOrigin:(NSPoint)origin
{
    NSRect frame = _frame;
    frame.origin = origin;
    [self setFrame:frame];
}
- (void)setFrameSize:(NSSize)size
{
    NSRect frame = _frame;
    frame.size = size;
    [self setFrame:frame];
}
- (BOOL)isFlipped { return NO; }
- (NSWindow *)window
{
    NSView *root = [self pearsRootView];
    NSResponder *owner = root.nextResponder;
    return [owner isKindOfClass:[NSWindow class]] ? (NSWindow *)owner : nil;
}
- (NSView *)pearsRootView
{
    NSView *root = self;
    while (root.superview)
        root = root.superview;
    return root;
}

- (BOOL)pearsConvertPointToWindow:(NSPoint)point result:(NSPoint *)result
{
    NSView *view = self;
    PearsViewPoint converted = {point.x, point.y};
    while (view) {
        NSView *parent = view.superview;
        PearsViewPoint next;
        NSRect frame = view.frame;
        NSRect bounds = view.bounds;
        if (pears_view_point_to_parent(converted,
                (PearsViewRect){frame.origin.x, frame.origin.y, frame.size.width, frame.size.height},
                (PearsViewRect){bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height},
                parent ? parent.isFlipped : NO, view.isFlipped, &next) != 0)
            return NO;
        converted = next;
        view = parent;
    }
    *result = NSMakePoint(converted.x, converted.y);
    return YES;
}

- (BOOL)pearsConvertPointFromWindow:(NSPoint)point result:(NSPoint *)result
{
    NSView *parent = _superview;
    PearsViewPoint converted = {point.x, point.y};
    if (parent) {
        NSPoint inParent;
        if (![parent pearsConvertPointFromWindow:point result:&inParent])
            return NO;
        converted = (PearsViewPoint){inParent.x, inParent.y};
    }
    NSRect frame = _frame;
    NSRect bounds = _bounds;
    PearsViewPoint local;
    if (pears_view_point_from_parent(converted,
            (PearsViewRect){frame.origin.x, frame.origin.y, frame.size.width, frame.size.height},
            (PearsViewRect){bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height},
            parent ? parent.isFlipped : NO, self.isFlipped, &local) != 0)
        return NO;
    *result = NSMakePoint(local.x, local.y);
    return YES;
}

- (NSPoint)convertPoint:(NSPoint)point toView:(NSView *)view
{
    NSPoint inWindow;
    NSView *sourceRoot = [self pearsRootView];
    NSView *targetRoot = view ? [view pearsRootView] : sourceRoot;
    if (sourceRoot != targetRoot ||
        ![self pearsConvertPointToWindow:point result:&inWindow])
        return point;
    if (!view)
        return inWindow;
    NSPoint converted;
    return [view pearsConvertPointFromWindow:inWindow result:&converted] ? converted : point;
}

- (NSPoint)convertPoint:(NSPoint)point fromView:(NSView *)view
{
    if (!view) {
        NSPoint converted;
        return [self pearsConvertPointFromWindow:point result:&converted] ? converted : point;
    }
    NSView *sourceRoot = [view pearsRootView];
    if (sourceRoot != [self pearsRootView])
        return point;
    NSPoint inWindow;
    if (![view pearsConvertPointToWindow:point result:&inWindow])
        return point;
    NSPoint converted;
    return [self pearsConvertPointFromWindow:inWindow result:&converted] ? converted : point;
}

static NSRect rect_from_points(NSPoint a, NSPoint b, NSPoint c, NSPoint d)
{
    PearsViewRect result = pears_view_rect_from_corners(
        (PearsViewPoint){a.x, a.y}, (PearsViewPoint){b.x, b.y},
        (PearsViewPoint){c.x, c.y}, (PearsViewPoint){d.x, d.y});
    return NSMakeRect(result.x, result.y, result.width, result.height);
}

- (NSRect)convertRect:(NSRect)rect toView:(NSView *)view
{
    NSPoint a = [self convertPoint:rect.origin toView:view];
    NSPoint b = [self convertPoint:NSMakePoint(NSMaxX(rect), rect.origin.y) toView:view];
    NSPoint c = [self convertPoint:NSMakePoint(rect.origin.x, NSMaxY(rect)) toView:view];
    NSPoint d = [self convertPoint:NSMakePoint(NSMaxX(rect), NSMaxY(rect)) toView:view];
    return rect_from_points(a, b, c, d);
}

- (NSRect)convertRect:(NSRect)rect fromView:(NSView *)view
{
    NSPoint a = [self convertPoint:rect.origin fromView:view];
    NSPoint b = [self convertPoint:NSMakePoint(NSMaxX(rect), rect.origin.y) fromView:view];
    NSPoint c = [self convertPoint:NSMakePoint(rect.origin.x, NSMaxY(rect)) fromView:view];
    NSPoint d = [self convertPoint:NSMakePoint(NSMaxX(rect), NSMaxY(rect)) fromView:view];
    return rect_from_points(a, b, c, d);
}

- (NSView *)hitTest:(NSPoint)point
{
    if (self.isHiddenOrHasHiddenAncestor)
        return nil;
    PearsViewPoint local;
    NSView *parent = _superview;
    if (pears_view_point_from_parent((PearsViewPoint){point.x, point.y},
            (PearsViewRect){_frame.origin.x, _frame.origin.y, _frame.size.width, _frame.size.height},
            (PearsViewRect){_bounds.origin.x, _bounds.origin.y, _bounds.size.width, _bounds.size.height},
            parent ? parent.isFlipped : NO, self.isFlipped, &local) != 0)
        return nil;
    NSPoint localPoint = NSMakePoint(local.x, local.y);
    if (!NSPointInRect(localPoint, _bounds))
        return nil;

    NSArray<NSView *> *children = self.subviews;
    for (NSUInteger index = children.count; index > 0; index--) {
        NSView *hit = [children[index - 1] hitTest:localPoint];
        if (hit)
            return hit;
    }
    return self;
}
- (NSView *)superview { return _superview; }
- (BOOL)isHidden
{
    return [objc_getAssociatedObject(self, &PearsViewHiddenKey) boolValue];
}
- (void)setHidden:(BOOL)hidden
{
    if (self.isHidden == hidden)
        return;
    objc_setAssociatedObject(self, &PearsViewHiddenKey, @(hidden),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (BOOL)isHiddenOrHasHiddenAncestor
{
    for (NSView *view = self; view != nil; view = view.superview) {
        if (view.isHidden)
            return YES;
    }
    return NO;
}
- (NSUInteger)autoresizingMask
{
    return [objc_getAssociatedObject(self, &PearsViewAutoresizingMaskKey)
        unsignedIntegerValue];
}
- (void)setAutoresizingMask:(NSUInteger)mask
{
    // TODO: Apply the stored mask when the superview's bounds change.
    objc_setAssociatedObject(self, &PearsViewAutoresizingMaskKey, @(mask),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSArray<NSView *> *)subviews
{
    return _subviews == nil ? @[] : [_subviews copy];
}

// The base view has no appearance; subclasses can render the supplied region.
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
}

// The current renderer redraws synchronously; false is intentionally a no-op.
- (void)setNeedsDisplay:(BOOL)needsDisplay
{
    if (needsDisplay)
        [self display];
}

// A window redraws the entire content tree; detached views have no context.
- (void)display
{
    if (self.isHiddenOrHasHiddenAncestor)
        return;
    NSView *root = self;
    while (root.superview)
        root = root.superview;
    NSResponder *responder = root.nextResponder;
    if ([responder isKindOfClass:[NSWindow class]])
        [(NSWindow *)responder display];
    else
        [self drawRect:_bounds];
}

- (void)addSubview:(NSView *)view
{
    if (view == nil || view.superview == self)
        return;
    // Prevent cycles, including adding self. Failure behavior is provisional.
    for (NSView *ancestor = self; ancestor != nil; ancestor = ancestor.superview) {
        if (ancestor == view)
            return;
    }
    [view removeFromSuperview];
    if (_subviews == nil)
        _subviews = [NSMutableArray new];
    [_subviews addObject:view];
    view->_superview = self;
    view.nextResponder = self;
    [self setNeedsDisplay:YES];
}

- (void)removeFromSuperview
{
    NSView *parent = _superview;
    if (parent == nil)
        return;
    // Keep the child alive while its parent drops the owning reference.
    __attribute__((objc_precise_lifetime)) NSView *keepAlive = self;
    (void)keepAlive;
    if (self.nextResponder == parent)
        self.nextResponder = nil;
    _superview = nil;
    [parent->_subviews removeObjectIdenticalTo:self];
    [parent setNeedsDisplay:YES];
}

@end
