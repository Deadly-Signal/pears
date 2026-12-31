// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassEffectView.h>
#import <AppKit/NSGlassEffectContainerView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSViewCornerConfiguration.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSVisualEffectView.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSHashTable.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <CoreGraphics/CGPath.h>
#import <math.h>

static char PearsGlassGroupMembersKey;
static char PearsGlassLastResolvedRadiusKey;
static char PearsGlassSubtreeBlendingStyleKey;
static char PearsGlassResolvedTintKey;
static char PearsGlassMaskGenerationKey;
static char PearsGlassBackdropStateKey;
static char PearsGlassContainerGenerationKey;
static char PearsGlassClipsToBoundsKey;

static NSArray *PearsGlassCreateContentConstraints(NSView *child, NSView *parent)
{
    Class constraintClass = NSClassFromString(@"NSLayoutConstraint");
    SEL make = NSSelectorFromString(
        @"constraintWithItem:attribute:relatedBy:toItem:attribute:multiplier:constant:");
    SEL activate = NSSelectorFromString(@"activateConstraints:");
    if (constraintClass == Nil || ![constraintClass respondsToSelector:make] ||
        ![constraintClass respondsToSelector:activate])
        return nil;

    NSMutableArray *constraints = [NSMutableArray arrayWithCapacity:4];
    // NSLayoutAttributeLeft, Right, Top, Bottom.
    for (NSNumber *attribute in @[@1, @2, @3, @4]) {
        id constraint = ((id (*)(id, SEL, id, NSInteger, NSInteger, id,
            NSInteger, double, double))objc_msgSend)(
            constraintClass, make, child, attribute.integerValue, 0, parent,
            attribute.integerValue, 1.0, 0.0);
        if (constraint == nil)
            return nil;
        [constraints addObject:constraint];
    }
    SEL translates = NSSelectorFromString(@"setTranslatesAutoresizingMaskIntoConstraints:");
    if ([child respondsToSelector:translates])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(child, translates, NO);
    ((void (*)(id, SEL, id))objc_msgSend)(constraintClass, activate, constraints);
    return constraints;
}

static NSHashTable *PearsGlassMembersForGroup(
    NSGlassEffectContainerView *container, NSString *identifier, BOOL create)
{
    if (container == nil || identifier.length == 0)
        return nil;
    NSMutableDictionary<NSString *, NSHashTable *> *groups =
        objc_getAssociatedObject(container, &PearsGlassGroupMembersKey);
    if (groups == nil && create) {
        groups = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(container, &PearsGlassGroupMembersKey, groups,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSHashTable *members = groups[identifier];
    if (members == nil && create) {
        members = [NSHashTable weakObjectsHashTable];
        groups[identifier] = members;
    }
    return members;
}

static void PearsGlassUnregisterGroupMember(NSGlassEffectView *view,
                                             NSGlassEffectContainerView *container,
                                             NSString *identifier)
{
    if (container == nil || identifier.length == 0)
        return;
    NSHashTable *members =
        PearsGlassMembersForGroup(container, identifier, NO);
    [members removeObject:view];
    if (members.count != 0)
        return;
    NSMutableDictionary *groups =
        objc_getAssociatedObject(container, &PearsGlassGroupMembersKey);
    [groups removeObjectForKey:identifier];
    if (groups.count == 0)
        objc_setAssociatedObject(container, &PearsGlassGroupMembersKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static NSGlassEffectContainerView *PearsGlassEnclosingContainer(NSView *view)
{
    for (NSView *ancestor = view.superview; ancestor != nil;
         ancestor = ancestor.superview) {
        if ([ancestor isKindOfClass:[NSGlassEffectContainerView class]])
            return (NSGlassEffectContainerView *)ancestor;
    }
    return nil;
}

@interface NSGlassEffectView ()
- (void)_sizeContentViewToBounds;
- (double)_resolvedCornerRadius;
- (void)_viewDidChangeEffectiveCornerRadii;
- (void)_invalidateResolvedCornerRadius;
- (void)_updateEnclosingGlassEffectContainer;
- (void)_updateGlassClipping;
@end

@implementation NSGlassEffectView

// The `_path` property backs the Tahoe ivar `__path` (0x278); dynamic
// dispatch keeps the autosynthesis from expecting an ivar name match.
@dynamic _path;

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _variant = 0;
        _interactionState = 0;
        _subduedState = 0;
        _scrimState = 0;
        _contentLensing = 0;
        _adaptiveAppearance = 0;
        _useReducedShadowRadius = 0;
        _groupIdentifier.object = nil;
        _groupIdentifier.reserved = NULL;
        _actualCornerRadius = 0.0;
        __path = NULL;
        _disableEmbeddingCount = 0;
    }
    return self;
}

// Public macOS 26 surface ----------------------------------------------------

- (double)cornerRadius { return _actualCornerRadius; }
- (id)_cornerConfiguration
{
    _NSCornerRadius *radius =
        [_NSCornerRadius fixedRadius:[self _resolvedCornerRadius]];
    return [NSViewCornerConfiguration configurationWithRadius:radius];
}

- (void)setCornerRadius:(double)radius
{
    if (!isfinite(radius) || radius < 0.0)
        radius = 0.0;
    if (_actualCornerRadius == radius)
        return;
    _actualCornerRadius = radius;
    NSNumber *generation = objc_getAssociatedObject(self, &PearsGlassMaskGenerationKey);
    objc_setAssociatedObject(self, &PearsGlassMaskGenerationKey,
                             @((generation.unsignedLongLongValue) + 1),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _invalidateResolvedCornerRadius];
    [self setNeedsDisplay:YES];
}

- (NSColor *)tintColor { return _tintColor; }
- (void)setTintColor:(NSColor *)color
{
    // NSColor instances can be equivalent without being pointer-identical.
    if (_tintColor == color || [_tintColor isEqual:color])
        return;
    _tintColor = color;
    objc_setAssociatedObject(self, &PearsGlassResolvedTintKey, color,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _viewDidChangeEffectiveCornerRadii];
    objc_setAssociatedObject(self, &PearsGlassBackdropStateKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self pearsUpdateLayerCorners];
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];
    NSRect bounds = NSIntersectionRect(self.bounds, dirtyRect);
    if (NSIsEmptyRect(bounds) || [NSGraphicsContext currentContext] == nil)
        return;
    // A layered local approximation: material base, a state-sensitive veil,
    // then the caller tint. Actual sibling/window pixels require private
    // WindowServer sampling and are intentionally not fabricated.
    BOOL dark = NO;
    id appearance = ((id (*)(id, SEL))objc_msgSend)(
        self, NSSelectorFromString(@"effectiveAppearance"));
    if (appearance != nil &&
        [appearance respondsToSelector:
            NSSelectorFromString(@"bestMatchFromAppearancesWithNames:")]) {
        id match = ((id (*)(id, SEL, id))objc_msgSend)(
            appearance,
            NSSelectorFromString(@"bestMatchFromAppearancesWithNames:"),
            @[ @"NSAppearanceNameDarkAqua", @"NSAppearanceNameAqua" ]);
        dark = [match isEqual:@"NSAppearanceNameDarkAqua"];
    }
    double materialLevel = (_variant == 0) ? 0.90 :
                           (_variant == 1) ? 0.84 : 0.94;
    NSColor *base = dark
        ? [NSColor colorWithCalibratedWhite:1.0 - materialLevel alpha:1.0]
        : [NSColor colorWithCalibratedWhite:materialLevel alpha:1.0];
    double alpha = _interactionState == 0 ? 0.12 : 0.19;
    if (_subduedState != 0)
        alpha *= 0.65;
    if (_scrimState != 0)
        alpha = fmin(0.50, alpha + 0.12);
    if (_adaptiveAppearance != 0)
        alpha = fmin(0.45, alpha + 0.04);
    [[base colorWithAlphaComponent:alpha] setFill];
    NSRectFill(bounds);
    if (_tintColor != nil) {
        double tintAlpha = [(NSColor *)_tintColor alphaComponent] * 0.18;
        [[(NSColor *)_tintColor colorWithAlphaComponent:tintAlpha] setFill];
        NSRectFill(bounds);
    }
    objc_setAssociatedObject(self, &PearsGlassBackdropStateKey,
                             @{ @"blendStyle": @([self _vibrantBlendingStyleForSubtree]),
                                @"interaction": @(_interactionState),
                                @"maskGeneration": @((
                                    [objc_getAssociatedObject(self, &PearsGlassMaskGenerationKey)
                                        unsignedLongLongValue])) },
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSView *)contentView { return _contentView; }
- (void)setContentView:(NSView *)view
{
    if (_contentView == view)
        return;
    NSArray *oldConstraints = _contentViewConstraints;
    SEL deactivate = NSSelectorFromString(@"deactivateConstraints:");
    Class constraintClass = NSClassFromString(@"NSLayoutConstraint");
    if (oldConstraints != nil && constraintClass != Nil &&
        [constraintClass respondsToSelector:deactivate])
        ((void (*)(id, SEL, id))objc_msgSend)(constraintClass, deactivate,
                                               oldConstraints);
    _contentViewConstraints = nil;
    // NSView's addSubview contract reparents explicitly assigned content.
    [_contentView removeFromSuperview];
    _contentView = view;
    if (view != nil) {
        if (view.superview != self)
            [self addSubview:view];
        _contentViewConstraints = PearsGlassCreateContentConstraints(view, self);
        if (_contentViewConstraints == nil) {
            // Fallback is used only when constraint construction/activation is
            // unavailable; geometry setters and layout keep it synchronized.
            [self _sizeContentViewToBounds];
        }
    }
    [self setNeedsLayout:YES];
}

- (NSView *)hitTest:(NSPoint)point
{
    NSView *hit = [super hitTest:point];
    return hit == self ? nil : hit;
}

- (NSSize)intrinsicContentSize
{
    return _contentView != nil ? ((NSView *)_contentView).intrinsicContentSize
                               : NSMakeSize(-1.0, -1.0);
}

- (BOOL)clipsToBounds
{
    return [objc_getAssociatedObject(self, &PearsGlassClipsToBoundsKey)
        boolValue];
}
- (void)setClipsToBounds:(BOOL)bounds
{
    if (self.clipsToBounds == bounds)
        return;
    objc_setAssociatedObject(self, &PearsGlassClipsToBoundsKey, @(bounds),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _updateGlassClipping];
    [self setNeedsDisplay:YES];
}

// Private Tahoe surface ------------------------------------------------------

- (long long)style { return _variant; }
- (void)setStyle:(long long)style
{
    if (_variant == style)
        return;
    _variant = style;
    objc_setAssociatedObject(self, &PearsGlassBackdropStateKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (long long)_variant { return _variant; }
- (void)set_variant:(long long)variant
{
    if (_variant == variant)
        return;
    _variant = variant;
    objc_setAssociatedObject(self, &PearsGlassBackdropStateKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (NSString *)_subvariant { return (__bridge NSString *)_subvariant; }
- (void)set_subvariant:(NSString *)subvariant
{
    if ((__bridge id)_subvariant == subvariant)
        return;
    if (_subvariant != NULL)
        CFBridgingRelease(_subvariant);
    _subvariant = (__bridge_retained void *)subvariant;
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (NSString *)_groupIdentifier { return _groupIdentifier.object; }
- (void)set_groupIdentifier:(NSString *)identifier
{
    id oldIdentifier = _groupIdentifier.object;
    if (oldIdentifier == identifier || [oldIdentifier isEqual:identifier])
        return;
    PearsGlassUnregisterGroupMember(self, _enclosingGlassEffectContainerView,
                                    oldIdentifier);
    _groupIdentifier.object = identifier;
    [self _updateEnclosingGlassEffectContainer];
    [self setNeedsDisplay:YES];
}

- (long long)_interactionState { return _interactionState; }
- (void)set_interactionState:(long long)state
{
    if (_interactionState == state)
        return;
    _interactionState = state;
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (long long)_subduedState { return _subduedState; }
- (void)set_subduedState:(long long)state
{
    if (_subduedState == state)
        return;
    _subduedState = state;
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (long long)_scrimState { return _scrimState; }
- (void)set_scrimState:(long long)state
{
    if (_scrimState == state)
        return;
    _scrimState = state;
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (long long)_contentLensing { return _contentLensing; }
- (void)set_contentLensing:(long long)lensing
{
    if (_contentLensing == lensing)
        return;
    _contentLensing = lensing;
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (long long)_adaptiveAppearance { return _adaptiveAppearance; }
- (void)set_adaptiveAppearance:(long long)appearance
{
    if (_adaptiveAppearance == appearance)
        return;
    _adaptiveAppearance = appearance;
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (BOOL)_useReducedShadowRadius { return _useReducedShadowRadius; }
- (void)set_useReducedShadowRadius:(BOOL)radius
{
    if (_useReducedShadowRadius == radius)
        return;
    _useReducedShadowRadius = radius;
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (void *)_path { return __path; }
- (void)_setPath:(void *)path
{
    if (__path == path)
        return;
    CGPathRef replacement = path == NULL ? NULL : CGPathRetain((CGPathRef)path);
    if (__path != NULL)
        CGPathRelease((CGPathRef)__path);
    __path = (void *)replacement;
    NSNumber *generation = objc_getAssociatedObject(self, &PearsGlassMaskGenerationKey);
    objc_setAssociatedObject(self, &PearsGlassMaskGenerationKey,
                             @((generation.unsignedLongLongValue) + 1),
                              OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsGlassBackdropStateKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self pearsUpdateLayerCorners];
    [self setNeedsDisplay:YES];
}

- (unsigned long long)_vibrantBlendingStyleForSubtree
{
    NSNumber *style = objc_getAssociatedObject(
        self, &PearsGlassSubtreeBlendingStyleKey);
    return style != nil ? style.unsignedLongLongValue : 0;
}
- (void)_setVibrantBlendingStyleForSubtree:(unsigned long long)subtree
{
    if ([self _vibrantBlendingStyleForSubtree] == subtree)
        return;
    objc_setAssociatedObject(self, &PearsGlassSubtreeBlendingStyleKey,
                             @(subtree), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
    objc_setAssociatedObject(self, &PearsGlassBackdropStateKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _updateEnclosingGlassEffectContainer];
}

- (long long)_disableEmbeddingCount { return _disableEmbeddingCount; }
- (void)set_disableEmbeddingCount:(long long)count
{
    _disableEmbeddingCount = count > 0 ? count : 0;
}

- (void)_incrementDisableEmbedding
{
    if (_disableEmbeddingCount == -1)
        return; // Sticky sentinel: embedding stays permanently disabled.
    _disableEmbeddingCount += 1;
}

- (void)_decrementDisableEmbedding
{
    if (_disableEmbeddingCount <= 0)
        return;
    _disableEmbeddingCount -= 1;
}

- (NSGlassEffectContainerView *)_enclosingGlassEffectContainerView
{
    return _enclosingGlassEffectContainerView;
}

- (long long)_scrollPocketElementStyle
{
    // Tahoe uses the scroll-pocket glass element style for this view.
    return 1;
}

- (void)layout
{
    [super layout];
    [self _sizeContentViewToBounds];
    [self _viewDidChangeEffectiveCornerRadii];
}

- (void)_sizeContentViewToBounds
{
    if (_contentView != nil) {
        NSArray *constraints = _contentViewConstraints;
        if (constraints != nil && [constraints count] != 0)
            return;
        NSRect bounds = self.bounds;
        ((NSView *)_contentView).frame =
            NSMakeRect(bounds.origin.x, bounds.origin.y,
                       bounds.size.width, bounds.size.height);
    }
}

- (void)_updateGlassClipping
{
    if (!self.wantsLayer)
        return;
    id layer = self.layer;
    SEL selector = NSSelectorFromString(@"setMasksToBounds:");
    if ([layer respondsToSelector:selector])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(layer, selector,
                                                self.clipsToBounds);
    [self pearsUpdateLayerCorners];
}

- (double)_resolvedCornerRadius
{
    NSRect bounds = self.bounds;
    double maximum = fmin(fabs(bounds.size.width), fabs(bounds.size.height)) / 2.0;
    return fmin(_actualCornerRadius, maximum);
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self _sizeContentViewToBounds];
    [self _invalidateResolvedCornerRadius];
    [self setNeedsDisplay:YES];
}

- (void)setBounds:(NSRect)bounds
{
    [super setBounds:bounds];
    [self _sizeContentViewToBounds];
    [self _invalidateResolvedCornerRadius];
    [self setNeedsDisplay:YES];
}

- (void)setBoundsSize:(NSSize)size
{
    [super setBoundsSize:size];
    [self _sizeContentViewToBounds];
    [self _invalidateResolvedCornerRadius];
    [self setNeedsDisplay:YES];
}

- (void)_invalidateResolvedCornerRadius
{
    objc_setAssociatedObject(self, &PearsGlassLastResolvedRadiusKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _viewDidChangeEffectiveCornerRadii];
}

- (void)_viewDidChangeEffectiveCornerRadii
{
    [super _viewDidChangeEffectiveCornerRadii];
    NSNumber *resolved =
        objc_getAssociatedObject(self, &PearsGlassLastResolvedRadiusKey);
    double radius = [self _resolvedCornerRadius];
    if (resolved != nil && resolved.doubleValue == radius)
        return;
    objc_setAssociatedObject(self, &PearsGlassLastResolvedRadiusKey,
                             @(radius), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSVisualEffectView *materialView =
        [self isKindOfClass:[NSVisualEffectView class]]
            ? (NSVisualEffectView *)self : nil;
    if (materialView != nil)
        materialView.materialCornerRadius = radius;
    [self pearsUpdateLayerCorners];
    [self _updateGlassClipping];
    [self setNeedsDisplay:YES];
}

- (void)renewGState
{
    [super renewGState];
    id effects = _effectsViewIfExists;
    if ([effects respondsToSelector:@selector(renewGState)])
        [effects renewGState];
    id window = self.window;
    SEL renewSelector = NSSelectorFromString(@"_renewGState");
    if ([window respondsToSelector:renewSelector])
        ((void (*)(id, SEL))objc_msgSend)(window, renewSelector);
    objc_setAssociatedObject(self, &PearsGlassBackdropStateKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)viewDidChangeEffectiveAppearance
{
    [super viewDidChangeEffectiveAppearance];
    objc_setAssociatedObject(self, &PearsGlassBackdropStateKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (void)viewDidMoveToWindow
{
    [super viewDidMoveToWindow];
    [self _updateEnclosingGlassEffectContainer];
    [self setNeedsLayout:YES];
    [self _windowChangedKeyState];
}

- (void)removeFromSuperview
{
    PearsGlassUnregisterGroupMember(self, _enclosingGlassEffectContainerView,
                                    _groupIdentifier.object);
    _enclosingGlassEffectContainerView = nil;
    [super removeFromSuperview];
}

- (void)viewWillMoveToWindow:(NSWindow *)window
{
    [super viewWillMoveToWindow:window];
    (void)window;
}

- (void)viewDidHide
{
    [super viewDidHide];
    id effects = _effectsViewIfExists;
    if ([effects respondsToSelector:@selector(setHidden:)])
        [effects setHidden:YES];
    [self setNeedsDisplay:YES];
}

- (void)viewDidUnhide
{
    [super viewDidUnhide];
    id effects = _effectsViewIfExists;
    if ([effects respondsToSelector:@selector(setHidden:)])
        [effects setHidden:NO];
    [self setNeedsDisplay:YES];
}

- (void)_windowChangedKeyState
{
    [super _windowChangedKeyState];
    // State zero follows the containing window's active state; explicit
    // interaction values remain caller-controlled.
    if (_interactionState == 0)
        _interactionState = self.window != nil && self.window.isKeyWindow ? 1 : 0;
    [self setNeedsDisplay:YES];
}

- (void)_updateEnclosingGlassEffectContainer
{
    NSGlassEffectContainerView *container =
        PearsGlassEnclosingContainer(self);
    if (_enclosingGlassEffectContainerView != container) {
        PearsGlassUnregisterGroupMember(self, _enclosingGlassEffectContainerView,
                                        _groupIdentifier.object);
        _enclosingGlassEffectContainerView = container;
    }
    NSString *identifier = _groupIdentifier.object;
    if (container != nil && identifier.length != 0) {
        [PearsGlassMembersForGroup(container, identifier, YES)
            addObject:self];
    }
    if (container != nil)
        [container setNeedsLayout:YES];
    NSNumber *generation =
        objc_getAssociatedObject(container, &PearsGlassContainerGenerationKey);
    if (container != nil)
        objc_setAssociatedObject(container, &PearsGlassContainerGenerationKey,
            @((generation.unsignedLongLongValue) + 1),
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsGlassBackdropStateKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)dealloc
{
    if (__path != NULL)
        CGPathRelease((CGPathRef)__path);
}

@end
