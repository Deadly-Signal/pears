// SPDX-License-Identifier: MIT
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>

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
