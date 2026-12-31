// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarView.h>
#import <AppKit/NSTouchBar.h>
#import <AppKit/NSViewController.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSTouchBarViewBarsKey;

@implementation NSTouchBarView
- (instancetype)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _defaultItemPadding = 8.0;
        _arrangedViewsNeedsUpdate = 1;
    }
    return self;
}
- (NSArray *)touchBars { return objc_getAssociatedObject(self, &NSTouchBarViewBarsKey); }
- (void)setTouchBars:(NSArray *)bars {
    objc_setAssociatedObject(self, &NSTouchBarViewBarsKey, [bars copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsLayout:YES];
}
- (NSTouchBarItemTree *)itemTree { return _itemTree; }
- (void)setItemTree:(NSTouchBarItemTree *)tree { _itemTree = tree; [self setNeedsLayout:YES]; }
- (double)defaultItemPadding { return _defaultItemPadding; }
- (void)setDefaultItemPadding:(double)value { _defaultItemPadding = value < 0 ? 0 : value; [self setNeedsLayout:YES]; }
- (signed char)isInCustomizationPalette { return _isInCustomizationPalette; }
- (void)setIsInCustomizationPalette:(signed char)value { _isInCustomizationPalette = value != 0; [self setNeedsLayout:YES]; }
- (signed char)allowsTransitionAnimations { return !_suppressesTransitionAnimations; }
- (void)setAllowsTransitionAnimations:(signed char)value { _suppressesTransitionAnimations = value == 0; }
- (signed char)layingOutSubviews { return _layingOutTouchBar; }
- (signed char)isLayingOut { return _layingOutTouchBar; }
- (signed char)isMissingEscKeyReplacement { return _isMissingEscKeyReplacement; }
- (void)setMissingEscKeyReplacement:(signed char)value { _isMissingEscKeyReplacement = value != 0; }
- (signed char)requiresReducedMetricsCompression { return _requiresReducedMetricsCompression; }
- (void)setRequiresReducedMetricsCompression:(signed char)value { _requiresReducedMetricsCompression = value != 0; [self setNeedsLayout:YES]; }
- (NSLayoutXAxisAnchor *)visualCenterXAnchor {
    SEL selector = @selector(centerXAnchor);
    if (![self respondsToSelector:selector]) return nil;
    return ((NSLayoutXAxisAnchor *(*)(id, SEL))objc_msgSend)(self, selector);
}
- (NSView *)newContainerViewForItem:(NSTouchBarItem *)item {
    NSView *view = item.view;
    if (view == nil && item.viewController != nil) view = item.viewController.view;
    return view ?: [[NSView alloc] initWithFrame:NSZeroRect];
}
- (NSRect)rectForItem:(NSTouchBarItem *)item {
    for (NSView *view in self.subviews) {
        if (view == item.view || view == item.viewController.view) return view.frame;
    }
    return NSZeroRect;
}
- (NSView *)hitTest:(NSPoint)point {
    if (!NSPointInRect(point, self.bounds)) return nil;
    return [super hitTest:point];
}
- (void)layout {
    _layingOutTouchBar = 1;
    NSArray *bars = self.touchBars;
    NSMutableArray *views = [[NSMutableArray alloc] init];
    for (NSTouchBar *bar in bars) {
        for (NSTouchBarItem *item in bar.items) {
            NSView *view = item.view ?: item.viewController.view;
            if (view != nil && ![views containsObject:view]) [views addObject:view];
        }
    }
    CGFloat x = 0;
    CGFloat availableHeight = self.bounds.size.height;
    for (NSView *view in views) {
        NSSize size = view.fittingSize;
        if (size.width <= 0) size.width = view.frame.size.width;
        if (size.height <= 0) size.height = availableHeight;
        if (size.width <= 0) size.width = 1;
        [view setFrame:NSMakeRect(x, (availableHeight - size.height) / 2.0, size.width, size.height)];
        if (view.superview != self) [self addSubview:view];
        x += size.width + _defaultItemPadding;
    }
    _arrangedViews = [views copy];
    _arrangedViewsNeedsUpdate = 0;
    _layingOutTouchBar = 0;
}
- (void)updateLayer { [self layout]; }
- (BOOL)wantsUpdateLayer { return YES; }
- (BOOL)isFlipped { return YES; }
- (void)encodeWithCoder:(NSCoder *)coder { (void)coder; }
- (instancetype)initWithCoder:(NSCoder *)coder {
    NSRect frame = [coder respondsToSelector:@selector(decodeRectForKey:)] ?
        [coder decodeRectForKey:@"NSFrame"] : NSZeroRect;
    return [self initWithFrame:frame];
}
@end
