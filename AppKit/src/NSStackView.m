// SPDX-License-Identifier: MIT
#import <AppKit/NSStackView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsStackDistributionKey;

@implementation NSStackView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _orientation = NSUserInterfaceLayoutOrientationHorizontal;
        _alignment = NSLayoutAttributeCenterY;
        objc_setAssociatedObject(self, &PearsStackDistributionKey,
            @(NSStackViewDistributionGravityAreas), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        _spacing = 0.0;
        _private = [[NSMutableArray alloc] init];
    }
    return self;
}

+ (instancetype)stackViewWithViews:(NSArray<NSView *> *)views
{
    NSStackView *stack = [[self alloc] initWithFrame:NSZeroRect];
    for (NSView *view in views)
        [stack addArrangedSubview:view];
    return stack;
}

- (id)delegate { return _delegate; }
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (NSUserInterfaceLayoutOrientation)orientation { return _orientation; }
- (void)setOrientation:(NSUserInterfaceLayoutOrientation)value
{
    if (value == NSUserInterfaceLayoutOrientationHorizontal ||
        value == NSUserInterfaceLayoutOrientationVertical)
        _orientation = value;
}
- (NSLayoutAttribute)alignment { return _alignment; }
- (void)setAlignment:(NSLayoutAttribute)value { _alignment = value; }
- (NSEdgeInsets)edgeInsets { return _edgeInsets; }
- (void)setEdgeInsets:(NSEdgeInsets)value { _edgeInsets = value; }
- (NSStackViewDistribution)distribution
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsStackDistributionKey);
    return value == nil ? NSStackViewDistributionGravityAreas : value.longLongValue;
}
- (void)setDistribution:(NSStackViewDistribution)value
{
    if (value >= NSStackViewDistributionGravityAreas &&
        value <= NSStackViewDistributionEqualCentering)
        objc_setAssociatedObject(self, &PearsStackDistributionKey, @(value),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (double)spacing { return _spacing; }
- (void)setSpacing:(double)value { _spacing = value; }
- (signed char)isBaselineRelativeArrangement
{
    return _flags._baselineRelativeArrangement;
}
- (void)setBaselineRelativeArrangement:(signed char)value
{
    _flags._baselineRelativeArrangement = value != 0;
}
- (signed char)detachesHiddenViews { return _flags._detachesHiddenViews; }
- (void)setDetachesHiddenViews:(signed char)value
{
    _flags._detachesHiddenViews = value != 0;
}

- (NSArray<NSView *> *)arrangedSubviews
{
    return [_private copy] ?: @[];
}

- (NSArray<NSView *> *)detachedViews
{
    // TODO: Hidden-view detachment requires visibility observation and constraint
    // rebuilding; state is exposed, but no views are detached in this slice.
    return @[];
}

- (void)addArrangedSubview:(NSView *)subview
{
    [self insertArrangedSubview:subview atIndex:(long long)[_private count]];
}

- (void)insertArrangedSubview:(NSView *)subview atIndex:(long long)index
{
    if (subview == nil || subview == self ||
        [_private indexOfObjectIdenticalTo:subview] != NSNotFound)
        return;
    NSUInteger count = [_private count];
    if (index < 0)
        index = 0;
    if ((unsigned long long)index > count)
        index = (long long)count;
    if (subview.superview != self)
        [self addSubview:subview];
    [_private insertObject:subview atIndex:(NSUInteger)index];
    // TODO: Generate and activate distribution/alignment/spacing constraints.
    // This state slice intentionally does not position or render arranged views.
}

- (void)removeArrangedSubview:(NSView *)subview
{
    NSUInteger index = [_private indexOfObjectIdenticalTo:subview];
    if (index != NSNotFound)
        [_private removeObjectAtIndex:index];
}

- (void)removeView:(NSView *)view
{
    [self removeArrangedSubview:view];
    [view removeFromSuperview];
}

- (void)willRemoveSubview:(NSView *)subview
{
    [self removeArrangedSubview:subview];
}

// TODO: NSLayoutConstraint-backed layout, hidden-view detachment, baseline
// alignment and rendering are not implemented by this configuration-only slice.
@end
