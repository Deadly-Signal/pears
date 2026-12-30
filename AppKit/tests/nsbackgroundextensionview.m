// SPDX-License-Identifier: MIT
#import <AppKit/NSBackgroundExtensionView.h>
#import <AppKit/NSView.h>
#import <Foundation/NSString.h>
#include <assert.h>

@interface NSBackgroundExtensionTestView : NSView
@end

@implementation NSBackgroundExtensionTestView
- (NSSize)intrinsicContentSize
{
    return NSMakeSize(40, 20);
}
@end

@interface NSBackgroundExtensionPartialSizeView : NSView
@end

@implementation NSBackgroundExtensionPartialSizeView
- (NSSize)intrinsicContentSize
{
    return NSMakeSize(55, -1);
}
@end

int main(void)
{
    NSBackgroundExtensionView *background =
        [[NSBackgroundExtensionView alloc] initWithFrame:NSMakeRect(0, 0, 100,
                                                                     60)];
    assert(background != nil);

    // Defaults: blur enabled, automatic content placement on.
    assert(background.disableBlurEffects == 0);
    assert(background.clipsToBoundsToSafeArea == 0);
    assert(background.automaticallyPlacesContentView == 1);
    assert(background.disableAutomaticLayout == 0);
    assert(background.observationToken == nil);
    assert(background.contentView == nil);
    assert(background.widthConsumption == 1.0);

    // disableAutomaticLayout is the inverse of automatic placement.
    background.disableAutomaticLayout = 1;
    assert(background.disableAutomaticLayout == 1);
    assert(background.automaticallyPlacesContentView == 0);
    background.disableAutomaticLayout = 0;
    assert(background.automaticallyPlacesContentView == 1);

    // Blur disable toggles independently.
    background.disableBlurEffects = 1;
    assert(background.disableBlurEffects == 1);
    background.disableBlurEffects = -7;
    assert(background.disableBlurEffects == 1);
    background.disableBlurEffects = 0;

    // Safe-area clipping state is normalized and invalidates layout/display
    // through the same view-facing state transition.
    background.clipsToBoundsToSafeArea = -1;
    assert(background.clipsToBoundsToSafeArea == 1);
    background.clipsToBoundsToSafeArea = 0;
    assert(background.clipsToBoundsToSafeArea == 0);

    // Observation tokens are strongly retained and replaceable.
    NSObject *token = [[NSObject alloc] init];
    background.observationToken = token;
    assert(background.observationToken == token);
    // A delivered observation invalidates the extension view for refresh.
    [background observeValueForKeyPath:@"frame"
                              ofObject:token
                                change:nil
                               context:NULL];
    // Events attributed to a different source must not be accepted as the
    // currently installed token's observation.
    [background observeValueForKeyPath:@"frame"
                              ofObject:background
                                change:nil
                               context:NULL];
    background.observationToken = nil;
    assert(background.observationToken == nil);
    // A stale callback after token removal is harmless.
    [background observeValueForKeyPath:@"frame"
                              ofObject:background
                                change:nil
                               context:NULL];

    // Content view lifecycle and frame pinning.
    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    background.contentView = content;
    assert(background.contentView == content);
    assert(content.superview == background);
    assert(content.frame.size.width == 100 && content.frame.size.height == 60);

    NSView *replacement = [[NSView alloc] initWithFrame:NSZeroRect];
    background.contentView = replacement;
    assert(replacement.superview == background);
    assert(content.superview == nil);

    // Replacing the tracked view must not detach it from a different owner if
    // it was reparented independently while still held as contentView.
    NSView *externalOwner = [[NSView alloc] initWithFrame:NSZeroRect];
    [externalOwner addSubview:replacement];
    assert(replacement.superview == externalOwner);
    background.contentView = nil;
    assert(replacement.superview == externalOwner);

    // Installing a view already owned elsewhere transfers it to this view.
    background.contentView = replacement;
    assert(replacement.superview == background);

    // updateEffectsView is part of the Tahoe surface.
    [background updateEffectsView];

    // Layout keeps the content view filling the bounds.
    background.frame = NSMakeRect(0, 0, 220, 90);
    [background layout];
    assert(replacement.frame.size.width == 220 &&
           replacement.frame.size.height == 90);

    // Automatic placement centers a measurable intrinsic content size.
    NSBackgroundExtensionTestView *measured =
        [[NSBackgroundExtensionTestView alloc] initWithFrame:NSZeroRect];
    background.contentView = measured;
    [background layout];
    assert(measured.frame.origin.x == 90 && measured.frame.origin.y == 35);
    assert(measured.frame.size.width == 40 && measured.frame.size.height == 20);

    // Width consumption reserves a fraction of the available horizontal
    // extent while preserving centered placement and the vertical policy.
    background.widthConsumption = 0.5;
    [background layout];
    assert(measured.frame.origin.x == 90 && measured.frame.size.width == 40);
    NSView *wideIntrinsic = [[NSView alloc] initWithFrame:NSZeroRect];
    background.contentView = wideIntrinsic;
    [background layout];
    assert(wideIntrinsic.frame.origin.x == 55);
    assert(wideIntrinsic.frame.size.width == 110);
    background.widthConsumption = 2.0;
    assert(background.widthConsumption == 1.0);
    background.widthConsumption = -1.0;
    assert(background.widthConsumption == 1.0);

    // An unspecified intrinsic axis keeps the available bounds on that axis.
    NSBackgroundExtensionPartialSizeView *partial =
        [[NSBackgroundExtensionPartialSizeView alloc] initWithFrame:NSZeroRect];
    background.contentView = partial;
    [background layout];
    assert(partial.frame.origin.x == 82.5 && partial.frame.origin.y == 0);
    assert(partial.frame.size.width == 55 && partial.frame.size.height == 90);

    // Intrinsic dimensions larger than the available bounds are capped.
    NSBackgroundExtensionTestView *larger =
        [[NSBackgroundExtensionTestView alloc] initWithFrame:NSZeroRect];
    background.frame = NSMakeRect(0, 0, 20, 10);
    background.contentView = larger;
    [background layout];
    assert(larger.frame.size.width == 20 && larger.frame.size.height == 10);

    // Invalid available extents are clamped to zero rather than producing
    // negative content dimensions or a non-finite centered origin.
    background.frame = NSMakeRect(0, 0, -30, 10);
    background.contentView = larger;
    [background layout];
    assert(larger.frame.size.width == 0 && larger.frame.size.height == 10);
    assert(larger.frame.origin.x == 0 && larger.frame.origin.y == 0);

    // Disabling automatic placement restores full-bounds content geometry.
    background.frame = NSMakeRect(0, 0, 220, 90);
    background.contentView = measured;
    background.automaticallyPlacesContentView = 0;
    [background layout];
    assert(measured.frame.origin.x == 0 && measured.frame.origin.y == 0);
    assert(measured.frame.size.width == 220 && measured.frame.size.height == 90);

    // Boolean-like controls accept any nonzero value as true.
    background.automaticallyPlacesContentView = -1;
    assert(background.automaticallyPlacesContentView == 1);

    return 0;
}
