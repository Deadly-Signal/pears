// SPDX-License-Identifier: MIT
#import <AppKit/NSBackgroundExtensionView.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <AppKit/NSWindow.h>
#import <objc/runtime.h>
#import <objc/message.h>

static const void *PearsBackgroundClipsToSafeAreaKey =
    &PearsBackgroundClipsToSafeAreaKey;
static const void *PearsBackgroundWidthConsumptionKey =
    &PearsBackgroundWidthConsumptionKey;
static const void *PearsBackgroundObservationSourceKey =
    &PearsBackgroundObservationSourceKey;
static const void *PearsBackgroundObservationPathKey =
    &PearsBackgroundObservationPathKey;
static const void *PearsBackgroundEdgesKey = &PearsBackgroundEdgesKey;
static const void *PearsBackgroundGenerationKey = &PearsBackgroundGenerationKey;

@protocol PearsBackgroundObservationTokenAccessors
- (id)object;
- (NSString *)keyPath;
@end

static BOOL PearsBackgroundSizeIsUsable(double value)
{
    // AppKit's no-intrinsic-size sentinel is a negative value. Treat NaNs and
    // infinities as unusable too, rather than allowing them into view geometry.
    return value >= 0.0 && value < 1.0e100;
}

static double PearsBackgroundAvailableSize(double value)
{
    // A view can temporarily have non-finite or negative bounds during
    // constraint updates. Those values cannot describe usable content area.
    if (!(value > 0.0) || value >= 1.0e100)
        return 0.0;
    return value;
}

@implementation NSBackgroundExtensionView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        observationToken.object = nil;
        observationToken.reserved[0] = NULL;
        observationToken.reserved[1] = NULL;
        observationToken.reserved[2] = NULL;
        _disableBlurEffects = 0;
        automaticallyPlacesContentView = 1;
        effectsView = nil;
    }
    return self;
}

- (signed char)disableBlurEffects { return _disableBlurEffects; }
- (void)setDisableBlurEffects:(signed char)effects
{
    effects = effects ? 1 : 0;
    if (_disableBlurEffects == effects)
        return;
    _disableBlurEffects = effects;
    [self updateEffectsView];
    [self setNeedsDisplay:YES];
}

- (signed char)clipsToBoundsToSafeArea
{
    return [objc_getAssociatedObject(self, PearsBackgroundClipsToSafeAreaKey)
                boolValue] ? 1 : 0;
}

- (void)setClipsToBoundsToSafeArea:(signed char)clips
{
    clips = clips ? 1 : 0;
    if (self.clipsToBoundsToSafeArea == clips)
        return;
    objc_setAssociatedObject(self, PearsBackgroundClipsToSafeAreaKey,
                             @(clips), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (signed char)automaticallyPlacesContentView
{
    return automaticallyPlacesContentView;
}

- (double)widthConsumption
{
    NSNumber *value =
        objc_getAssociatedObject(self, PearsBackgroundWidthConsumptionKey);
    return value != nil ? value.doubleValue : 1.0;
}

- (void)setWidthConsumption:(double)consumption
{
    if (!(consumption >= 0.0) || consumption >= 1.0e100)
        consumption = 1.0;
    if (consumption > 1.0)
        consumption = 1.0;
    if (self.widthConsumption == consumption)
        return;
    objc_setAssociatedObject(self, PearsBackgroundWidthConsumptionKey,
                             @(consumption), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsLayout:YES];
}

- (void)setAutomaticallyPlacesContentView:(signed char)places
{
    places = places ? 1 : 0;
    if (automaticallyPlacesContentView == places)
        return;
    automaticallyPlacesContentView = places;
    [self setNeedsLayout:YES];
}

- (signed char)disableAutomaticLayout
{
    // Tahoe exposes this as the inverse of automaticallyPlacesContentView.
    return automaticallyPlacesContentView ? 0 : 1;
}
- (void)setDisableAutomaticLayout:(signed char)layout
{
    [self setAutomaticallyPlacesContentView:layout ? 0 : 1];
}

- (id)observationToken { return observationToken.object; }
- (void)setObservationToken:(id)token
{
    if (observationToken.object == token)
        return;
    // The ivar is a strong Objective-C object slot. ARC retains the new token
    // before releasing the previous value, making self-assignment safe.
    observationToken.object = token;
    id source = nil;
    NSString *path = nil;
    if ([token respondsToSelector:@selector(object)])
        source = [(id<PearsBackgroundObservationTokenAccessors>)token object];
    if ([token respondsToSelector:@selector(keyPath)])
        path = [(id<PearsBackgroundObservationTokenAccessors>)token keyPath];
    objc_setAssociatedObject(self, PearsBackgroundObservationSourceKey, source,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, PearsBackgroundObservationPathKey, path,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    [self updateEffectsView];
}

- (void)dealloc
{
    // Drop the registered token before superclass teardown so an observation
    // source cannot continue delivering updates to a partially destroyed view.
    observationToken.object = nil;
}

- (NSView *)contentView { return contentView; }
- (void)setContentView:(NSView *)view
{
    if (contentView == view)
        return;
    NSView *oldContentView = contentView;
    contentView = view;
    if (oldContentView.superview == self)
        [oldContentView removeFromSuperview];
    if (view != nil && view.superview != self)
        [self addSubview:view];
    [self setNeedsLayout:YES];
    [self updateEffectsView];
}

- (void)updateEffectsView
{
    NSNumber *generation =
        objc_getAssociatedObject(self, PearsBackgroundGenerationKey);
    objc_setAssociatedObject(self, PearsBackgroundGenerationKey,
                             @(generation.unsignedLongLongValue + 1),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id effects = effectsView;
    if ([effects respondsToSelector:@selector(setHidden:)])
        [effects setHidden:_disableBlurEffects != 0 || self.hidden];
    if ([effects respondsToSelector:@selector(setNeedsDisplay:)])
        [effects setNeedsDisplay:YES];
    id window = self.window;
    SEL updateSelector = NSSelectorFromString(@"_updateBackgroundExtensionView:");
    if ([window respondsToSelector:updateSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(window, updateSelector, self);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary *)change
                       context:(void *)context
{
    (void)change;
    (void)context;
    id token = observationToken.object;
    id expectedSource =
        objc_getAssociatedObject(self, PearsBackgroundObservationSourceKey);
    NSString *expectedPath =
        objc_getAssociatedObject(self, PearsBackgroundObservationPathKey);
    if (token == nil ||
        (expectedSource != nil && object != expectedSource) ||
        (expectedPath != nil && ![expectedPath isEqualToString:keyPath]))
        return;
    [self updateEffectsView];
}

- (void)layout
{
    [super layout];
    NSRect bounds = self.bounds;
    bounds.size.width = PearsBackgroundAvailableSize(bounds.size.width);
    bounds.size.height = PearsBackgroundAvailableSize(bounds.size.height);
    NSRect extensionBounds = NSInsetRect(bounds, -bounds.size.width,
                                         -bounds.size.height);
    if (!isfinite(extensionBounds.origin.x) ||
        !isfinite(extensionBounds.origin.y) ||
        !isfinite(extensionBounds.size.width) ||
        !isfinite(extensionBounds.size.height))
        extensionBounds = bounds;
    if ([self clipsToBoundsToSafeArea]) {
        // Safe-area geometry is not exposed by this NSView surface; constrain
        // extension to the local bounds rather than leaking beyond the host.
        extensionBounds = bounds;
    }
    if (contentView != nil) {
        NSSize size = bounds.size;
        if (!automaticallyPlacesContentView) {
            contentView.frame = bounds;
            return;
        }
        NSSize intrinsicSize = [contentView intrinsicContentSize];
        // Resolve each axis independently: NSView permits an intrinsic size
        // to be unspecified on one axis while providing the other. Clamp each
        // usable intrinsic dimension to the available extent before centering.
        double widthLimit = bounds.size.width * self.widthConsumption;
        if (PearsBackgroundSizeIsUsable(intrinsicSize.width))
            size.width = intrinsicSize.width < widthLimit
                             ? intrinsicSize.width : widthLimit;
        if (PearsBackgroundSizeIsUsable(intrinsicSize.height))
            size.height = intrinsicSize.height < bounds.size.height
                              ? intrinsicSize.height : bounds.size.height;
        contentView.frame = NSMakeRect(
            bounds.origin.x + (bounds.size.width - size.width) / 2.0,
            bounds.origin.y + (bounds.size.height - size.height) / 2.0,
            size.width, size.height);
    }
    if (effectsView != nil) {
        NSRect previous = effectsView.frame;
        if (!NSEqualRects(effectsView.frame, extensionBounds))
            effectsView.frame = extensionBounds;
        effectsView.hidden = _disableBlurEffects != 0;
        if (!NSEqualRects(previous, extensionBounds))
            [effectsView setNeedsDisplay:YES];
    }
    NSRect edges = NSMakeRect(bounds.origin.x - extensionBounds.origin.x,
                              bounds.origin.y - extensionBounds.origin.y,
                              extensionBounds.size.width - bounds.size.width,
                              extensionBounds.size.height - bounds.size.height);
    NSRect oldEdges = [objc_getAssociatedObject(self, PearsBackgroundEdgesKey)
                           rectValue];
    if (!NSEqualRects(edges, oldEdges)) {
        objc_setAssociatedObject(self, PearsBackgroundEdgesKey,
            [NSValue valueWithRect:edges], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self setNeedsDisplay:YES];
        [self updateEffectsView];
    }
}

@end
