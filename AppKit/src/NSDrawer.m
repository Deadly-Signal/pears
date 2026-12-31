// SPDX-License-Identifier: MIT
#import <AppKit/NSDrawer.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSApplication.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <float.h>
#import <math.h>

static char NSDrawerContentViewKey;
static char NSDrawerContentSizeKey;
static char NSDrawerMinimumSizeKey;
static char NSDrawerMaximumSizeKey;
static char NSDrawerResizeHandleKey;
@interface NSDrawer (PearsSaveName)
- (NSString *)name;
@end

static NSString *NSDrawerOpenPercentageDefaultsKey(NSDrawer *drawer)
{
    NSString *name = [drawer name];
    if (name.length == 0) {
        NSString *windowTitle = drawer.parentWindow.title ?: @"";
        name = [NSString stringWithFormat:@"%@.%lu", windowTitle,
                (unsigned long)drawer.edge];
    }
    return [NSString stringWithFormat:@"NSDrawerOpenPercentage.%@", name];
}
@interface NSWindow (NSDrawerPresentationHooks)
- (void)setFrame:(NSRect)frame display:(BOOL)display;
- (void)setContentSize:(NSSize)size;
- (void)makeKeyAndOrderFront:(id)sender;
- (void)orderOut:(id)sender;
- (void)addChildWindow:(NSWindow *)child ordered:(long long)order;
- (void)removeChildWindow:(NSWindow *)child;
@end

@interface NSView (NSDrawerAutoresizingHooks)
- (void)setAutoresizingMask:(NSUInteger)mask;
- (void)addSubview:(NSView *)view;
- (void)setFrame:(NSRect)frame;
- (NSView *)hitTest:(NSPoint)point;
@end

@interface NSDrawerResizeHandle : NSView
@property(nonatomic, weak) NSDrawer *drawer;
@end

@implementation NSDrawerResizeHandle
- (NSView *)hitTest:(NSPoint)point
{
    NSRect bounds = self.bounds;
    double grip = 9.0;
    BOOL inside = NO;
    switch (self.drawer.edge) {
        case NSDrawerMinX: inside = point.x >= NSMaxX(bounds) - grip; break;
        case NSDrawerMaxX: inside = point.x <= bounds.origin.x + grip; break;
        case NSDrawerMinY: inside = point.y >= NSMaxY(bounds) - grip; break;
        case NSDrawerMaxY: inside = point.y <= bounds.origin.y + grip; break;
        default: break;
    }
    return inside && NSPointInRect(point, bounds) ? self : nil;
}
- (void)mouseDown:(NSEvent *)event { [self.drawer mouseDown:event]; }
@end

static BOOL NSDrawerIsValidEdge(NSDrawerEdge edge) {
    return edge >= NSDrawerMinX && edge <= NSDrawerMaxY;
}

static BOOL NSDrawerUsesHorizontalExtent(NSDrawerEdge edge) {
    return edge == NSDrawerMinX || edge == NSDrawerMaxX;
}

static void NSDrawerApplyContentGeometry(NSDrawer *drawer) {
    NSView *view = drawer.contentView;
    if (view == nil) {
        return;
    }
    NSSize size = drawer.contentSize;
    NSWindow *parent = drawer.parentWindow;
    NSView *parentView = parent.contentView;
    if (parentView != nil) {
        NSSize available = parentView.frame.size;
        if (NSDrawerUsesHorizontalExtent(drawer.edge)) {
            size.height = fmin(size.height,
                               fmax(0.0, available.height - drawer.leadingOffset -
                                            drawer.trailingOffset));
        } else {
            size.width = fmin(size.width,
                              fmax(0.0, available.width - drawer.leadingOffset -
                                           drawer.trailingOffset));
        }
    }
    [view setFrameSize:size];
    NSDrawerResizeHandle *handle =
        objc_getAssociatedObject(drawer, &NSDrawerResizeHandleKey);
    if (handle != nil)
        [handle setFrame:view.bounds];
}

static NSRect NSDrawerFrame(NSDrawer *drawer, float progress) {
    NSRect parent = drawer.parentWindow.frame;
    NSSize size = drawer.contentSize;
    NSRect frame = NSMakeRect(parent.origin.x, parent.origin.y,
                              size.width, size.height);
    switch (drawer.edge) {
        case NSDrawerMinX:
            frame.origin.x = parent.origin.x - size.width * (1.0 - progress);
            frame.origin.y = parent.origin.y +
                (parent.size.height - size.height) / 2.0;
            break;
        case NSDrawerMaxX:
            frame.origin.x = parent.origin.x + parent.size.width -
                size.width * progress;
            frame.origin.y = parent.origin.y +
                (parent.size.height - size.height) / 2.0;
            break;
        case NSDrawerMinY:
            frame.origin.x = parent.origin.x +
                (parent.size.width - size.width) / 2.0;
            frame.origin.y = parent.origin.y - size.height * (1.0-progress);
            break;
        case NSDrawerMaxY:
            frame.origin.x = parent.origin.x +
                (parent.size.width - size.width) / 2.0;
            frame.origin.y = parent.origin.y + parent.size.height -
                size.height * progress;
            break;
    }
    return frame;
}

static NSSize NSDrawerSizeFromValue(NSValue *value, NSSize fallback) {
    if (value == nil) {
        return fallback;
    }
    return value.sizeValue;
}

static double NSDrawerValidatedDimension(double value, double minimum,
                                         double maximum, double fallback) {
    if (!isfinite(value) || value < 0.0) {
        value = fallback;
    }
    if (value < minimum) {
        value = minimum;
    }
    if (value > maximum) {
        value = maximum;
    }
    return value;
}

static NSSize NSDrawerConstrainedSize(NSDrawer *drawer, NSSize size) {
    NSSize minimum = drawer.minContentSize;
    NSSize maximum = drawer.maxContentSize;
    NSSize current = NSDrawerSizeFromValue(
        objc_getAssociatedObject(drawer, &NSDrawerContentSizeKey), NSZeroSize);
    size.width = NSDrawerValidatedDimension(size.width, minimum.width,
                                            maximum.width, current.width);
    size.height = NSDrawerValidatedDimension(size.height, minimum.height,
                                             maximum.height, current.height);
    return size;
}

@implementation NSDrawer

- (instancetype)init {
    return [self initWithContentSize:NSMakeSize(100.0, 100.0)
                       preferredEdge:NSDrawerMinX];
}

- (instancetype)initWithContentSize:(NSSize)size preferredEdge:(NSDrawerEdge)edge {
    self = [super init];
    if (self != nil) {
        if (!NSDrawerIsValidEdge(edge))
            edge = NSDrawerMinX;
        _drawerState = NSDrawerClosedState;
        _drawerNextState = NSDrawerClosedState;
        _drawerEdge = edge;
        _drawerNextEdge = edge;
        _drawerPreferredEdge = edge;
        _drawerPercent = 0.0F;
        _drawerPercentSaved = 0.0F;
        _drawerLeadingOffset = 0.0;
        _drawerTrailingOffset = 0.0;
        objc_setAssociatedObject(self, &NSDrawerContentSizeKey,
                                 [NSValue valueWithSize:size],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &NSDrawerMinimumSizeKey,
                                 [NSValue valueWithSize:NSZeroSize],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &NSDrawerMaximumSizeKey,
                                 [NSValue valueWithSize:NSMakeSize(DBL_MAX, DBL_MAX)],
                                  OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &NSDrawerResizeHandleKey, nil,
                                  OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

- (NSWindow *)parentWindow { return _drawerParentWindow; }
- (void)setParentWindow:(NSWindow *)window {
    if (_drawerState == NSDrawerClosedState) {
        _drawerParentWindow = window;
        _drawerNextParentWindow = window;
    } else {
        _drawerNextParentWindow = window;
    }
}
- (id<NSDrawerDelegate>)delegate { return _drawerDelegate; }
- (void)setDelegate:(id<NSDrawerDelegate>)delegate { _drawerDelegate = delegate; }

- (NSView *)contentView {
    return objc_getAssociatedObject(self, &NSDrawerContentViewKey);
}

- (void)setContentView:(NSView *)view {
    NSView *oldView = self.contentView;
    if (oldView == view) {
        return;
    }
    if (oldView.window == _drawerWindow) {
        [_drawerWindow orderOut:nil];
        _drawerWindow.contentView = nil;
    }
    objc_setAssociatedObject(self, &NSDrawerResizeHandleKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [oldView removeFromSuperview];
    objc_setAssociatedObject(self, &NSDrawerContentViewKey, view,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (view != nil) {
        [self setContentSize:view.frame.size];
        NSDrawerApplyContentGeometry(self);
    }
}

- (NSDrawerEdge)preferredEdge { return (NSDrawerEdge)_drawerPreferredEdge; }
- (void)setPreferredEdge:(NSDrawerEdge)edge {
    if (NSDrawerIsValidEdge(edge)) {
        _drawerPreferredEdge = edge;
    }
}
- (NSDrawerState)state { return (NSDrawerState)_drawerState; }
- (NSDrawerEdge)edge { return (NSDrawerEdge)_drawerEdge; }
- (BOOL)isOpen { return _drawerState == NSDrawerOpenState; }

- (NSSize)contentSize {
    return NSDrawerSizeFromValue(objc_getAssociatedObject(self, &NSDrawerContentSizeKey),
                                 NSZeroSize);
}

- (void)setContentSize:(NSSize)size {
    NSSize constrainedSize = NSDrawerConstrainedSize(self, size);
    objc_setAssociatedObject(self, &NSDrawerContentSizeKey,
                             [NSValue valueWithSize:constrainedSize],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSDrawerApplyContentGeometry(self);
}

- (NSSize)minContentSize {
    return NSDrawerSizeFromValue(objc_getAssociatedObject(self, &NSDrawerMinimumSizeKey),
                                 NSZeroSize);
}

- (void)setMinContentSize:(NSSize)size {
    if (!isfinite(size.width) || size.width < 0.0) size.width = 0.0;
    if (!isfinite(size.height) || size.height < 0.0) size.height = 0.0;
    NSSize maximum = self.maxContentSize;
    if (maximum.width < size.width) maximum.width = size.width;
    if (maximum.height < size.height) maximum.height = size.height;
    objc_setAssociatedObject(self, &NSDrawerMaximumSizeKey,
                             [NSValue valueWithSize:maximum],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSDrawerMinimumSizeKey, [NSValue valueWithSize:size],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setContentSize:self.contentSize];
}

- (NSSize)maxContentSize {
    return NSDrawerSizeFromValue(objc_getAssociatedObject(self, &NSDrawerMaximumSizeKey),
                                 NSMakeSize(DBL_MAX, DBL_MAX));
}

- (void)setMaxContentSize:(NSSize)size {
    if (!isfinite(size.width) || size.width < 0.0) size.width = DBL_MAX;
    if (!isfinite(size.height) || size.height < 0.0) size.height = DBL_MAX;
    NSSize minimum = self.minContentSize;
    if (size.width < minimum.width) size.width = minimum.width;
    if (size.height < minimum.height) size.height = minimum.height;
    objc_setAssociatedObject(self, &NSDrawerMaximumSizeKey, [NSValue valueWithSize:size],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setContentSize:self.contentSize];
}

- (double)leadingOffset { return _drawerLeadingOffset; }
- (void)setLeadingOffset:(double)offset {
    _drawerLeadingOffset = isfinite(offset) ? fmax(0.0, offset) : 0.0;
    NSDrawerApplyContentGeometry(self);
}
- (double)trailingOffset { return _drawerTrailingOffset; }
- (void)setTrailingOffset:(double)offset {
    _drawerTrailingOffset = isfinite(offset) ? fmax(0.0, offset) : 0.0;
    NSDrawerApplyContentGeometry(self);
}

- (void)open {
    [self openOnEdge:self.preferredEdge];
}

- (void)openOnEdge:(NSDrawerEdge)edge {
    if (!NSDrawerIsValidEdge(edge)) {
        return;
    }
    if (self.parentWindow == nil || self.contentView == nil) {
        return;
    }
    if (_drawerState == NSDrawerOpenState || _drawerState == NSDrawerOpeningState) {
        return;
    }
    id<NSDrawerDelegate> delegate = self.delegate;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerShouldOpen:)] &&
        ![delegate drawerShouldOpen:self]) {
        return;
    }
    _drawerEdge = edge;
    _drawerNextEdge = edge;
    _drawerNextParentWindow = self.parentWindow;
    _drawerNextState = NSDrawerOpeningState;
    _drawerState = NSDrawerOpeningState;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerWillOpen:)]) {
        [delegate drawerWillOpen:self];
    }
    // Delegate callbacks may synchronously request the opposite transition.
    // Do not complete an opening transition that was superseded from a callback.
    if (_drawerState != NSDrawerOpeningState) {
        return;
    }
    NSNumber *savedPercentage = [[NSUserDefaults standardUserDefaults]
        objectForKey:NSDrawerOpenPercentageDefaultsKey(self)];
    float initialPercent = savedPercentage != nil &&
        isfinite(savedPercentage.floatValue)
        ? fminf(1.0F, fmaxf(0.0F, savedPercentage.floatValue)) : 0.0F;
    _drawerPercentSaved = initialPercent;
    _drawerState = NSDrawerOpenState;
    _drawerNextState = NSDrawerOpenState;
    _drawerPercent = initialPercent;
    NSDrawerApplyContentGeometry(self);
    NSRect drawerFrame = NSDrawerFrame(self, 1.0F);
    if (_drawerWindow == nil) {
        _drawerWindow = [[NSWindow alloc] initWithContentRect:drawerFrame
                                                   styleMask:0
                                                     backing:NSBackingStoreBuffered
                                                       defer:NO];
    }
    if (_drawerWindow != nil) {
        NSView *content = self.contentView;
        NSDrawerResizeHandle *handle =
            objc_getAssociatedObject(self, &NSDrawerResizeHandleKey);
        if (handle == nil) {
            handle = [[NSDrawerResizeHandle alloc] initWithFrame:content.bounds];
            handle.drawer = self;
            [content addSubview:handle];
            objc_setAssociatedObject(self, &NSDrawerResizeHandleKey, handle,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        _drawerWindow.contentView = content;
        if ([content respondsToSelector:@selector(setAutoresizingMask:)])
            [content setAutoresizingMask:0];
        if (self->_drawerPercent < 1.0F) {
            NSRect startFrame = NSDrawerFrame(self, self->_drawerPercent);
            [_drawerWindow setFrame:startFrame display:NO];
            NSUInteger firstStep = (NSUInteger)ceilf(self->_drawerPercent * 8.0F);
            for (NSUInteger step = firstStep + 1; step <= 8; step++) {
                float progress = (float)step / 8.0F;
                NSRect frame = NSDrawerFrame(self, progress);
                [_drawerWindow setFrame:frame display:YES];
                self->_drawerPercent = progress;
            }
        } else {
            [_drawerWindow setFrame:drawerFrame display:YES];
        }
        if ([self.parentWindow respondsToSelector:@selector(addChildWindow:ordered:)])
            [self.parentWindow addChildWindow:_drawerWindow ordered:1];
        [_drawerWindow makeKeyAndOrderFront:nil];
    }
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerDidOpen:)]) {
        [delegate drawerDidOpen:self];
    }
}

- (void)close {
    if (_drawerState == NSDrawerClosedState || _drawerState == NSDrawerClosingState) {
        return;
    }
    _drawerPercentSaved = _drawerPercent;
    id<NSDrawerDelegate> delegate = self.delegate;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerShouldClose:)] &&
        ![delegate drawerShouldClose:self]) {
        return;
    }
    if (_drawerState == NSDrawerClosedState || _drawerState == NSDrawerClosingState) {
        return;
    }
    _drawerNextState = NSDrawerClosingState;
    _drawerState = NSDrawerClosingState;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerWillClose:)]) {
        [delegate drawerWillClose:self];
    }
    // A will-close callback can reopen the drawer. That newer transition wins.
    if (_drawerState != NSDrawerClosingState) {
        return;
    }
    _drawerState = NSDrawerClosedState;
    _drawerNextState = NSDrawerClosedState;
    NSRect startFrame = NSDrawerFrame(self, 0.0F);
    if (_drawerWindow != nil) {
        for (NSUInteger step = 1; step <= 8; step++) {
            float progress = 1.0F - (float)step / 8.0F;
            NSRect frame = NSDrawerFrame(self, progress);
            [_drawerWindow setFrame:frame display:YES];
            _drawerPercent = progress;
        }
        [_drawerWindow setFrame:startFrame display:YES];
        [_drawerWindow orderOut:nil];
        if ([self.parentWindow respondsToSelector:@selector(removeChildWindow:)])
            [self.parentWindow removeChildWindow:_drawerWindow];
    }
    [[NSUserDefaults standardUserDefaults]
        setObject:@(_drawerPercentSaved)
           forKey:NSDrawerOpenPercentageDefaultsKey(self)];
    if (_drawerWindow.contentView == self.contentView)
        _drawerWindow.contentView = nil;
    _drawerParentWindow = _drawerNextParentWindow;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerDidClose:)]) {
        [delegate drawerDidClose:self];
    }
}

- (void)toggle:(id)sender {
    (void)sender;
    if (_drawerState == NSDrawerOpenState || _drawerState == NSDrawerOpeningState) {
        [self close];
    } else {
        [self open];
    }
}

- (NSString *)name { return _drawerSaveName; }
- (void)setName:(NSString *)name
{
    _drawerSaveName = [name copy];
    if (name.length == 0)
        return;
    id value = [[NSUserDefaults standardUserDefaults]
        objectForKey:NSDrawerOpenPercentageDefaultsKey(self)];
    if ([value respondsToSelector:@selector(floatValue)]) {
        float percentage = [value floatValue];
        if (isfinite(percentage))
            _drawerPercentSaved = fminf(1.0F, fmaxf(0.0F, percentage));
    }
}

- (void)mouseDown:(NSEvent *)event
{
    NSWindow *window = _drawerWindow;
    if (window == nil || _drawerState != NSDrawerOpenState)
        return;
    NSPoint down = [self.contentView convertPoint:event.locationInWindow
                                         fromView:nil];
    NSRect frame = self.contentView.frame;
    double grip = 9.0;
    BOOL onGrip = NO;
    switch (self.edge) {
        case NSDrawerMinX: onGrip = down.x >= NSMaxX(frame) - grip; break;
        case NSDrawerMaxX: onGrip = down.x <= frame.origin.x + grip; break;
        case NSDrawerMinY: onGrip = down.y >= NSMaxY(frame) - grip; break;
        case NSDrawerMaxY: onGrip = down.y <= frame.origin.y + grip; break;
        default: return;
    }
    if (!onGrip)
        return;
    NSPoint previous = event.locationInWindow;
    for (;;) {
        NSEvent *next = [[NSApplication sharedApplication]
            nextEventMatchingMask:NSEventMaskAny untilDate:nil
            inMode:@"NSDefaultRunLoopMode" dequeue:YES];
        if (next == nil || next.type == NSEventTypeLeftMouseUp)
            break;
        if (next.type != NSEventTypeLeftMouseDragged)
            continue;
        double delta = NSDrawerUsesHorizontalExtent(self.edge)
            ? next.locationInWindow.x - previous.x
            : next.locationInWindow.y - previous.y;
        if (self.edge == NSDrawerMinX || self.edge == NSDrawerMinY)
            delta = -delta;
        NSSize size = self.contentSize;
        if (NSDrawerUsesHorizontalExtent(self.edge))
            size.width += delta;
        else
            size.height += delta;
        [self setContentSize:size];
        [window setFrame:NSDrawerFrame(self, 1.0F) display:YES];
        previous = next.locationInWindow;
    }
}
@end
