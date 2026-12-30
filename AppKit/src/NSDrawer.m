// SPDX-License-Identifier: MIT
#import <AppKit/NSDrawer.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#import <float.h>

static char NSDrawerContentViewKey;
static char NSDrawerContentSizeKey;
static char NSDrawerMinimumSizeKey;
static char NSDrawerMaximumSizeKey;

static NSSize NSDrawerSizeFromValue(NSValue *value, NSSize fallback) {
    if (value == nil) {
        return fallback;
    }
    return value.sizeValue;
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
- (void)setParentWindow:(NSWindow *)window { _drawerParentWindow = window; }
- (id<NSDrawerDelegate>)delegate { return _drawerDelegate; }
- (void)setDelegate:(id<NSDrawerDelegate>)delegate { _drawerDelegate = delegate; }

- (NSView *)contentView {
    return objc_getAssociatedObject(self, &NSDrawerContentViewKey);
}

- (void)setContentView:(NSView *)view {
    objc_setAssociatedObject(self, &NSDrawerContentViewKey, view,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (view != nil) {
        [self setContentSize:view.frame.size];
    }
}

- (NSDrawerEdge)preferredEdge { return (NSDrawerEdge)_drawerPreferredEdge; }
- (void)setPreferredEdge:(NSDrawerEdge)edge { _drawerPreferredEdge = edge; }
- (NSDrawerState)state { return (NSDrawerState)_drawerState; }
- (NSDrawerEdge)edge { return (NSDrawerEdge)_drawerEdge; }
- (BOOL)isOpen { return _drawerState == NSDrawerOpenState; }

- (NSSize)contentSize {
    return NSDrawerSizeFromValue(objc_getAssociatedObject(self, &NSDrawerContentSizeKey),
                                 NSZeroSize);
}

- (void)setContentSize:(NSSize)size {
    objc_setAssociatedObject(self, &NSDrawerContentSizeKey, [NSValue valueWithSize:size],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSSize)minContentSize {
    return NSDrawerSizeFromValue(objc_getAssociatedObject(self, &NSDrawerMinimumSizeKey),
                                 NSZeroSize);
}

- (void)setMinContentSize:(NSSize)size {
    objc_setAssociatedObject(self, &NSDrawerMinimumSizeKey, [NSValue valueWithSize:size],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSSize)maxContentSize {
    return NSDrawerSizeFromValue(objc_getAssociatedObject(self, &NSDrawerMaximumSizeKey),
                                 NSMakeSize(DBL_MAX, DBL_MAX));
}

- (void)setMaxContentSize:(NSSize)size {
    objc_setAssociatedObject(self, &NSDrawerMaximumSizeKey, [NSValue valueWithSize:size],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (double)leadingOffset { return _drawerLeadingOffset; }
- (void)setLeadingOffset:(double)offset { _drawerLeadingOffset = offset; }
- (double)trailingOffset { return _drawerTrailingOffset; }
- (void)setTrailingOffset:(double)offset { _drawerTrailingOffset = offset; }

- (void)open {
    [self openOnEdge:self.preferredEdge];
}

- (void)openOnEdge:(NSDrawerEdge)edge {
    id<NSDrawerDelegate> delegate = self.delegate;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerShouldOpen:)] &&
        ![delegate drawerShouldOpen:self]) {
        return;
    }
    if (_drawerState == NSDrawerOpenState || _drawerState == NSDrawerOpeningState) {
        return;
    }
    _drawerNextEdge = edge;
    _drawerEdge = edge;
    _drawerState = NSDrawerOpeningState;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerWillOpen:)]) {
        [delegate drawerWillOpen:self];
    }
    _drawerState = NSDrawerOpenState;
    _drawerPercent = 1.0F;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerDidOpen:)]) {
        [delegate drawerDidOpen:self];
    }
}

- (void)close {
    id<NSDrawerDelegate> delegate = self.delegate;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerShouldClose:)] &&
        ![delegate drawerShouldClose:self]) {
        return;
    }
    if (_drawerState == NSDrawerClosedState || _drawerState == NSDrawerClosingState) {
        return;
    }
    _drawerState = NSDrawerClosingState;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerWillClose:)]) {
        [delegate drawerWillClose:self];
    }
    _drawerState = NSDrawerClosedState;
    _drawerPercent = 0.0F;
    if (delegate != nil && [delegate respondsToSelector:@selector(drawerDidClose:)]) {
        [delegate drawerDidClose:self];
    }
}

- (void)toggle:(id)sender {
    (void)sender;
    if (self.isOpen) {
        [self close];
    } else {
        [self open];
    }
}

@end
