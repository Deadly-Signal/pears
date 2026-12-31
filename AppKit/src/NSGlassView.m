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
    // TODO: Replace this deterministic tint when the private Tahoe
    // appearance- and background-aware tint selector is available.
    return [NSColor colorWithCalibratedWhite:1.0 alpha:0.18];
}

@end
