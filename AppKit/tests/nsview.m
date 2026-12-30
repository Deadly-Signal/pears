// SPDX-License-Identifier: MIT
// Focused checks for geometry-driven corner invalidation.
#import <AppKit/NSView.h>
#import <AppKit/NSViewCornerConfiguration.h>

@interface NSView (PearsCornerFixture)
- (void)_setObservingEffectiveCornerConfiguration:(BOOL)observing;
- (void)_windowChangedKeyState;
@end

@interface PearsAppearanceView : NSView
@property (nonatomic) NSUInteger appearanceChanges;
@end

@implementation PearsAppearanceView
- (void)viewDidChangeEffectiveAppearance
{
    self.appearanceChanges++;
    [super viewDidChangeEffectiveAppearance];
}
@end

@interface PearsConstraintView : NSView
@property (nonatomic) NSUInteger constraintUpdates;
@property (nonatomic) NSSize testIntrinsicSize;
@end

@implementation PearsConstraintView
- (NSSize)intrinsicContentSize { return self.testIntrinsicSize; }
- (void)updateConstraints
{
    self.constraintUpdates++;
    [super updateConstraints];
}
@end

int main(void)
{
    PearsConstraintView *constraintRoot =
        [[PearsConstraintView alloc] initWithFrame:NSMakeRect(0, 0, 50, 40)];
    PearsConstraintView *constraintChild =
        [[PearsConstraintView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    constraintChild.testIntrinsicSize = NSMakeSize(23, 17);
    [constraintRoot addSubview:constraintChild];
    if (constraintRoot.needsUpdateConstraints ||
        constraintChild.needsUpdateConstraints ||
        constraintChild.fittingSize.width != 23 ||
        constraintChild.fittingSize.height != 17)
        return 1;
    [constraintChild invalidateIntrinsicContentSize];
    if (!constraintRoot.needsUpdateConstraints ||
        !constraintChild.needsUpdateConstraints)
        return 1;
    [constraintRoot updateConstraintsForSubtreeIfNeeded];
    if (constraintRoot.needsUpdateConstraints ||
        constraintChild.needsUpdateConstraints ||
        constraintRoot.constraintUpdates != 1 ||
        constraintChild.constraintUpdates != 1)
        return 1;
    [constraintRoot updateConstraintsForSubtreeIfNeeded];
    if (constraintRoot.constraintUpdates != 1 ||
        constraintChild.constraintUpdates != 1)
        return 1;

    NSView *container = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSView *dependent = [[NSView alloc] initWithFrame:NSMakeRect(5, 5, 30, 20)];
    NSView *independent = [[NSView alloc] initWithFrame:NSMakeRect(5, 5, 30, 20)];
    [container addSubview:dependent];
    [container addSubview:independent];
    [dependent _setObservingEffectiveCornerConfiguration:YES];
    [dependent setNeedsDisplay:NO];
    [independent setNeedsDisplay:NO];

    [container setFrameSize:NSMakeSize(120, 60)];
    if (!dependent.needsDisplay || independent.needsDisplay)
        return 1;

    [dependent setCornerConfiguration:
        [NSViewCornerConfiguration configurationWithUniformRadius:
            [_NSCornerRadius fixedRadius:7.0]]];
    if (dependent._effectiveCornerRadii.topLeft != 7.0 ||
        dependent._effectiveCornerRadii.bottomRight != 7.0)
        return 1;
    [dependent setCornerConfiguration:
        [NSViewCornerConfiguration configurationWithUniformRadius:
            [_NSCornerRadius fixedRadius:11.0]]];
    if (dependent._effectiveCornerRadii.topLeft != 11.0)
        return 1;

    [dependent setNeedsDisplay:NO];
    [independent setNeedsDisplay:NO];
    [container setFrameOrigin:NSMakePoint(10, 15)];
    if (!dependent.needsDisplay || independent.needsDisplay)
        return 1;

    PearsAppearanceView *appearanceRoot =
        [[PearsAppearanceView alloc] initWithFrame:NSMakeRect(0, 0, 80, 60)];
    PearsAppearanceView *appearanceChild =
        [[PearsAppearanceView alloc] initWithFrame:NSMakeRect(0, 0, 20, 20)];
    [appearanceRoot addSubview:appearanceChild];
    [appearanceRoot setNeedsDisplay:NO];
    [appearanceChild setNeedsDisplay:NO];
    [appearanceRoot setNeedsLayout:NO];
    [appearanceChild setNeedsLayout:NO];
    [appearanceRoot _windowChangedKeyState];
    if (appearanceRoot.appearanceChanges != 1 ||
        appearanceChild.appearanceChanges != 1 ||
        !appearanceRoot.needsDisplay || !appearanceChild.needsDisplay ||
        !appearanceRoot.needsLayout || !appearanceChild.needsLayout)
        return 1;
    return 0;
}
