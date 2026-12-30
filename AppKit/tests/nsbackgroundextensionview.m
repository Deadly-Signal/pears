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

int main(void)
{
    NSBackgroundExtensionView *background =
        [[NSBackgroundExtensionView alloc] initWithFrame:NSMakeRect(0, 0, 100,
                                                                     60)];
    assert(background != nil);

    // Defaults: blur enabled, automatic content placement on.
    assert(background.disableBlurEffects == 0);
    assert(background.automaticallyPlacesContentView == 1);
    assert(background.disableAutomaticLayout == 0);
    assert(background.observationToken == nil);
    assert(background.contentView == nil);

    // disableAutomaticLayout is the inverse of automatic placement.
    background.disableAutomaticLayout = 1;
    assert(background.disableAutomaticLayout == 1);
    assert(background.automaticallyPlacesContentView == 0);
    background.disableAutomaticLayout = 0;
    assert(background.automaticallyPlacesContentView == 1);

    // Blur disable toggles independently.
    background.disableBlurEffects = 1;
    assert(background.disableBlurEffects == 1);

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

    // Disabling automatic placement restores full-bounds content geometry.
    background.automaticallyPlacesContentView = 0;
    [background layout];
    assert(measured.frame.origin.x == 0 && measured.frame.origin.y == 0);
    assert(measured.frame.size.width == 220 && measured.frame.size.height == 90);

    return 0;
}
