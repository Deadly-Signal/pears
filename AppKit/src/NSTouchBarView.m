// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarView.h>
#import <AppKit/NSTouchBar.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSTouchBarItemTree.h>
#import <AppKit/NSTouchBarLayout.h>
#import <AppKit/NSTouchBarItemAttributes.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSTouchBarViewBarsKey;
static char NSTouchBarViewAnimateNextLayoutKey;

@interface PBTouchBarViewLayoutItem : NSObject
@property NSSize preferredSize;
@property NSSize minSize;
@property NSSize compressedMinSize;
@property signed char participatesInOverflow;
@end
@implementation PBTouchBarViewLayoutItem
@end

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
- (signed char)_isTouchInsideContent:(NSPoint)point {
    // TODO: Account for the native overlay/indicator-inset content rect.
    NSRect content = NSIsEmptyRect(_contentRect) ? self.bounds : _contentRect;
    return NSPointInRect(point, content);
}
- (signed char)shouldAnimateNextLayoutPass {
    return [objc_getAssociatedObject(self, &NSTouchBarViewAnimateNextLayoutKey) boolValue];
}
- (void)setShouldAnimateNextLayoutPass:(signed char)value {
    // TODO: Consume this flag when transition animation installation is implemented.
    objc_setAssociatedObject(self, &NSTouchBarViewAnimateNextLayoutKey, @(value != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)withAnimationsSuppressed:(void (^)(void))block {
    if (block == nil) return;
    BOOL wasSuppressed = _suppressesTransitionAnimations;
    _suppressesTransitionAnimations = 1;
    @try {
        block();
    } @finally {
        _suppressesTransitionAnimations = wasSuppressed;
    }
}
- (void)_refreshSubviews { [self layout]; }
- (void)_updateArrangedViews {
    _arrangedViewsNeedsUpdate = 1;
    [self setNeedsLayout:YES];
}
- (void)layout {
    if (_layingOutTouchBar) return;
    _layingOutTouchBar = 1;
    NSArray *bars = self.touchBars;
    NSMutableArray *views = [[NSMutableArray alloc] init];
    for (NSTouchBar *bar in bars) {
        for (NSTouchBarItem *item in bar.items) {
            NSView *view = item.view ?: item.viewController.view;
            if (view != nil && ![views containsObject:view]) {
                [views addObject:view];
            }
        }
    }
    NSTouchBarLayout *layoutManager = [[NSTouchBarLayout alloc] initWithVisualCenterX:NSMidX(self.bounds)];
    layoutManager.defaultItemPadding = _defaultItemPadding;
    NSMutableArray *layoutItems = [[NSMutableArray alloc] initWithCapacity:views.count];
    for (NSUInteger index = 0; index < views.count; index++) {
        NSView *view = views[index];
        NSSize fitting = view.fittingSize;
        if (fitting.width <= 0.0) fitting.width = MAX(1.0, view.frame.size.width);
        if (fitting.height <= 0.0) fitting.height = self.bounds.size.height;
        PBTouchBarViewLayoutItem *layoutItem = [[PBTouchBarViewLayoutItem alloc] init];
        layoutItem.preferredSize = fitting;
        layoutItem.minSize = NSZeroSize;
        layoutItem.compressedMinSize = NSZeroSize;
        layoutItem.participatesInOverflow = 0;
        [layoutItems addObject:layoutItem];
    }
    NSArray *attributes = [layoutManager attributesOfItems:layoutItems centerItems:@[] givenSize:self.bounds.size];
    for (NSUInteger index = 0; index < views.count; index++) {
        NSView *view = views[index];
        NSRect frame = index < attributes.count ? [(NSTouchBarItemAttributes *)attributes[index] frame] : view.frame;
        NSSize fitting = [(PBTouchBarViewLayoutItem *)layoutItems[index] preferredSize];
        frame.size.width = fitting.width > 0.0 ? MIN(frame.size.width, fitting.width) : frame.size.width;
        frame.size.height = fitting.height > 0.0 ? MIN(self.bounds.size.height, fitting.height) : self.bounds.size.height;
        frame.origin.y = (self.bounds.size.height - frame.size.height) / 2.0;
        [view setFrame:frame];
        if (view.superview != self) [self addSubview:view];
    }
    for (NSView *oldView in _arrangedViews) if (![views containsObject:oldView] && oldView.superview == self) [oldView removeFromSuperview];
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
