// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassEffectContainerView.h>
#import <AppKit/NSGlassEffectView.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMutableArray.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>

static char PearsGlassContainerBlendingStyleKey;
static char PearsGlassContainerGenerationKey;

static NSArray *PearsGlassCreateEdgeConstraints(NSView *child, NSView *parent)
{
    Class constraintClass = NSClassFromString(@"NSLayoutConstraint");
    SEL make = NSSelectorFromString(
        @"constraintWithItem:attribute:relatedBy:toItem:attribute:multiplier:constant:");
    SEL activate = NSSelectorFromString(@"activateConstraints:");
    if (constraintClass == Nil || ![constraintClass respondsToSelector:make] ||
        ![constraintClass respondsToSelector:activate])
        return nil;

    NSMutableArray *constraints = [NSMutableArray arrayWithCapacity:4];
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
    ((void (*)(id, SEL, id))objc_msgSend)(constraintClass, activate,
                                          constraints);
    return constraints;
}

static void PearsGlassInvalidateMembers(NSView *view)
{
    if ([view isKindOfClass:[NSGlassEffectView class]]) {
        [view setNeedsDisplay:YES];
        [view setNeedsLayout:YES];
    }
    for (NSView *child in view.subviews)
        PearsGlassInvalidateMembers(child);
}

static void PearsGlassApplyBlendingStyle(NSView *view,
                                         unsigned long long style)
{
    if ([view isKindOfClass:[NSGlassEffectView class]]) {
        NSGlassEffectView *glassView = (NSGlassEffectView *)view;
        [glassView _setVibrantBlendingStyleForSubtree:style];
    }
    for (NSView *subview in view.subviews)
        PearsGlassApplyBlendingStyle(subview, style);
}

static void PearsGlassApplyBlendingToMembers(NSGlassEffectContainerView *container)
{
    unsigned long long style = [container _vibrantBlendingStyleForSubtree];
    for (NSView *subview in container.subviews) {
        // The content host is an implementation boundary, not itself a glass
        // member. Its descendants are still traversed for actual glass views.
        if (subview == container.contentView) {
            for (NSView *member in subview.subviews)
                PearsGlassApplyBlendingStyle(member, style);
        } else {
            PearsGlassApplyBlendingStyle(subview, style);
        }
    }
}

static void PearsGlassRefreshMembers(NSView *view)
{
    if ([view isKindOfClass:[NSGlassEffectView class]])
        [view setNeedsLayout:YES];
    for (NSView *subview in view.subviews)
        PearsGlassRefreshMembers(subview);
}

static void PearsGlassUpdateContentFrame(NSGlassEffectContainerView *container,
                                         BOOL hasConstraints)
{
    NSView *contentView = container.contentView;
    if (contentView == nil)
        return;
    if (hasConstraints)
        return;
    NSRect bounds = container.bounds;
    NSRect contentFrame = NSMakeRect(0, 0, bounds.size.width,
                                     bounds.size.height);
    if (!NSEqualRects(contentView.frame, contentFrame))
        contentView.frame = contentFrame;
}

static BOOL PearsGlassViewIsDescendantOfView(NSView *view, NSView *ancestor)
{
    for (NSView *parent = view.superview; parent != nil; parent = parent.superview) {
        if (parent == ancestor)
            return YES;
    }
    return NO;
}

static BOOL PearsGlassIsContainerMember(NSGlassEffectContainerView *container,
                                        NSView *view)
{
    if (view == nil || view == container || view == container.contentView)
        return NO;
    return view.superview == container ||
           (container.contentView != nil &&
            PearsGlassViewIsDescendantOfView(view, container.contentView));
}

static NSRect PearsGlassMemberBounds(NSView *container)
{
    NSRect memberBounds = NSZeroRect;
    BOOL hasMember = NO;

    for (NSView *subview in container.subviews) {
        // The content host is only a grouping boundary. Include its children
        // as members, rather than expanding the union to the host's full frame.
        NSArray<NSView *> *members = subview == [(NSGlassEffectContainerView *)container contentView]
            ? subview.subviews : @[ subview ];
        for (NSView *member in members) {
            NSRect frame = [container convertRect:member.bounds fromView:member];
            if (!hasMember) {
                memberBounds = frame;
                hasMember = YES;
            } else {
                memberBounds = NSUnionRect(memberBounds, frame);
            }
        }
    }
    return memberBounds;
}

static BOOL PearsGlassRectIsFinite(NSRect rect)
{
    return isfinite(rect.origin.x) && isfinite(rect.origin.y) &&
           isfinite(rect.size.width) && isfinite(rect.size.height);
}

static NSRect PearsGlassMemberInvalidationBounds(NSView *container,
                                                  NSRect memberBounds,
                                                  double spacing)
{
    if (!PearsGlassRectIsFinite(memberBounds) ||
        memberBounds.size.width <= 0.0 || memberBounds.size.height <= 0.0)
        return NSZeroRect;

    // Spacing contributes to the visible blend region around the member
    // union. Clamp expansion to the container bounds to avoid huge or invalid
    // invalidation rectangles when members extend outside the host.
    NSRect expanded = NSInsetRect(memberBounds, -spacing, -spacing);
    if (!PearsGlassRectIsFinite(expanded))
        return memberBounds;
    return NSIntersectionRect(expanded, container.bounds);
}

@implementation NSGlassEffectContainerView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _smoothness = 0.0;
    }
    return self;
}

- (double)spacing { return _smoothness; }
- (void)setSpacing:(double)spacing
{
    // Negative spacing is clamped to zero; spacing drives how smoothly the
    // glass materials of member views blend across shared regions.
    // Reject non-finite values as well: NaN can poison equality checks and
    // infinity is not a meaningful spacing distance for layout/rendering.
    double resolvedSpacing = isfinite(spacing) && spacing > 0.0 ? spacing : 0.0;
    if (_smoothness == resolvedSpacing)
        return;
    _smoothness = resolvedSpacing;
    NSNumber *generation =
        objc_getAssociatedObject(self, &PearsGlassContainerGenerationKey);
    objc_setAssociatedObject(self, &PearsGlassContainerGenerationKey,
                             @(generation.unsignedLongLongValue + 1),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    PearsGlassInvalidateMembers(self);
    PearsGlassRefreshMembers(self);
    [self setNeedsDisplay:YES];
}

- (NSView *)contentView { return _contentView; }
- (void)setContentView:(NSView *)view
{
    if (view == self || (view != nil && PearsGlassViewIsDescendantOfView(self, view)))
        return;
    if (_contentView == view)
        return;
    NSArray *oldConstraints = _contentViewConstraints;
    Class constraintClass = NSClassFromString(@"NSLayoutConstraint");
    SEL deactivate = NSSelectorFromString(@"deactivateConstraints:");
    if (oldConstraints != nil && constraintClass != Nil &&
        [constraintClass respondsToSelector:deactivate])
        ((void (*)(id, SEL, id))objc_msgSend)(constraintClass, deactivate,
                                               oldConstraints);
    _contentViewConstraints = nil;
    [_contentView removeFromSuperview];
    _contentView = view;
    if (view != nil) {
        if (view.superview != self)
            [self addSubview:view];
        _contentViewConstraints = PearsGlassCreateEdgeConstraints(view, self);
        if (_contentViewConstraints == nil)
            PearsGlassUpdateContentFrame(self, NO);
    }
    PearsGlassRefreshMembers(self);
    [self setNeedsDisplay:YES];
    [self setNeedsLayout:YES];
}

- (void)addSubview:(NSView *)view
{
    if (view == nil || view == self ||
        PearsGlassViewIsDescendantOfView(self, view))
        return;
    [super addSubview:view];
    if (PearsGlassIsContainerMember(self, view)) {
        PearsGlassApplyBlendingStyle(view,
                                     [self _vibrantBlendingStyleForSubtree]);
        PearsGlassRefreshMembers(view);
        [self setNeedsLayout:YES];
        [self setNeedsDisplay:YES];
    }
}

- (unsigned long long)_vibrantBlendingStyleForSubtree
{
    NSNumber *style = objc_getAssociatedObject(
        self, &PearsGlassContainerBlendingStyleKey);
    return style != nil ? style.unsignedLongLongValue : 0;
}
- (void)_setVibrantBlendingStyleForSubtree:(unsigned long long)subtree
{
    if ([self _vibrantBlendingStyleForSubtree] == subtree)
        return;
    objc_setAssociatedObject(self, &PearsGlassContainerBlendingStyleKey,
                             @(subtree), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    PearsGlassApplyBlendingToMembers(self);
    PearsGlassInvalidateMembers(self);
    [self setNeedsDisplay:YES];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    PearsGlassUpdateContentFrame(self, _contentViewConstraints != nil);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (void)setBounds:(NSRect)bounds
{
    [super setBounds:bounds];
    PearsGlassUpdateContentFrame(self, _contentViewConstraints != nil);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (void)layout
{
    [super layout];
    PearsGlassUpdateContentFrame(self, _contentViewConstraints != nil);
    PearsGlassApplyBlendingToMembers(self);
    PearsGlassRefreshMembers(self);
    // Invalidate only the region occupied by members; each member's local
    // fallback uses the same propagated blend style and group membership.
    NSRect memberBounds = PearsGlassMemberBounds(self);
    NSRect invalidationBounds =
        PearsGlassMemberInvalidationBounds(self, memberBounds, _smoothness);
    if (invalidationBounds.size.width > 0.0 &&
        invalidationBounds.size.height > 0.0)
        [self setNeedsDisplayInRect:invalidationBounds];
}

- (void)viewDidMoveToWindow
{
    [super viewDidMoveToWindow];
    PearsGlassUpdateContentFrame(self, _contentViewConstraints != nil);
    PearsGlassApplyBlendingToMembers(self);
    PearsGlassRefreshMembers(self);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (void)_windowChangedKeyState
{
    [super _windowChangedKeyState];
    [self setNeedsDisplay:YES];
}

@end
