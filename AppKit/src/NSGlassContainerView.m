// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassContainerView.h>

@implementation NSGlassContainerView

- (instancetype)initWithFrame:(NSRect)frame
{
    return [super initWithFrame:frame];
}

- (double)smoothness { return self.spacing; }
- (void)setSmoothness:(double)smoothness { self.spacing = smoothness; }

@end
