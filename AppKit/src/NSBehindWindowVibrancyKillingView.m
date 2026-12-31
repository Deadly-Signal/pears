// SPDX-License-Identifier: MIT
#import <AppKit/NSBehindWindowVibrancyKillingView.h>

@implementation NSBehindWindowVibrancyKillingView

- (instancetype)initWithFrame:(NSRect)frame
{
    return [super initWithFrame:frame];
}

// TODO: Register the vibrancy boundary with WindowServer when that service is
// available; this view intentionally draws no content in the local fallback.
- (signed char)isOpaque { return NO; }
- (void)drawRect:(NSRect)rect { (void)rect; }

@end
