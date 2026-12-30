// SPDX-License-Identifier: MIT
#import <AppKit/NSDrawer.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#import <float.h>
#import <math.h>

static char NSDrawerContentViewKey;
static char NSDrawerContentSizeKey;
static char NSDrawerMinimumSizeKey;
static char NSDrawerMaximumSizeKey;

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
    }
    return self;
}

- (NSWindow *)parentWindow { return _drawerParentWindow; }
- (void)setParentWindow:(NSWindow *)window {
    if (_drawerState == NSDrawerClosedState) {
        _drawerParentWindow = window;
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
    if (_drawerState == NSDrawerOpenState || _drawerState == NSDrawerOpeningState) {
        return;
    }
    id<NSDrawerDelegate> delegate = self.delegate;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerShouldOpen:)] &&
        ![delegate drawerShouldOpen:self]) {
        return;
    }
    _drawerNextEdge = edge;
    _drawerEdge = edge;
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
    _drawerState = NSDrawerOpenState;
    _drawerNextState = NSDrawerOpenState;
    _drawerPercent = 1.0F;
    NSDrawerApplyContentGeometry(self);
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerDidOpen:)]) {
        [delegate drawerDidOpen:self];
    }
}

- (void)close {
    if (_drawerState == NSDrawerClosedState || _drawerState == NSDrawerClosingState) {
        return;
    }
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
    _drawerPercent = 0.0F;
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

// TODO: Private NSDrawerWindow/NSDrawerFrame chrome is unavailable; this implementation
// maintains drawer state and content geometry without presenting native drawer chrome.
@end
