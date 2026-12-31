// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassView.h>
#import <AppKit/NSColor.h>

@implementation NSGlassView

- (instancetype)initWithFrame:(NSRect)frame
{
    return [super initWithFrame:frame];
}

+ (NSColor *)_intelligentLightTintColor
{
    // TODO: Replace the deterministic fallback with Tahoe's private
    // appearance- and background-aware intelligent-tint selection.
    return [NSColor colorWithCalibratedWhite:1.0 alpha:0.18];
}

@end
