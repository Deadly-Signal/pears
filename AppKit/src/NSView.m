// SPDX-License-Identifier: MIT
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>
#include "window/view_coordinates.h"

@interface NSView (PearsConversionPrivate)
- (NSView *)pearsRootView;
- (BOOL)pearsConvertPointToWindow:(NSPoint)point result:(NSPoint *)result;
- (BOOL)pearsConvertPointFromWindow:(NSPoint)point result:(NSPoint *)result;
@end

@implementation NSView {
    NSRect _frame;
    NSRect _bounds;
    __weak NSView *_superview;
    NSMutableArray<NSView *> *_subviews;
}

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
- (BOOL)isFlipped { return NO; }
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
- (NSView *)superview { return _superview; }
- (NSArray<NSView *> *)subviews
{
    return _subviews == nil ? @[] : [_subviews copy];
}

// The base view has no appearance; subclasses can render the supplied region.
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
}

// A window redraws the entire content tree; detached views have no context.
- (void)display
{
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
}

@end
