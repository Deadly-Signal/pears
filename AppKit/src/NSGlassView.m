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
    // Keep the tint subtle in the absence of Tahoe's private compositor
    // sampling API. The material view applies this as a tint overlay.
    return [NSColor colorWithCalibratedRed:0.96 green:0.98 blue:1.0 alpha:0.18];
}

@end
