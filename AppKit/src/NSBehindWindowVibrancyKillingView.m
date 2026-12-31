// SPDX-License-Identifier: MIT
#import <AppKit/NSBehindWindowVibrancyKillingView.h>

@implementation NSBehindWindowVibrancyKillingView

- (instancetype)initWithFrame:(NSRect)frame
{
    return [super initWithFrame:frame];
}

// TODO: Register the vibrancy boundary when a WindowServer boundary API is
// exported; this local fallback intentionally draws no content.
- (signed char)isOpaque { return NO; }
- (void)drawRect:(NSRect)rect { (void)rect; }

@end
