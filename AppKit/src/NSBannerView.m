// SPDX-License-Identifier: MIT
#import <AppKit/NSBannerView.h>
#import <AppKit/NSVisualEffectView.h>
#include <limits.h>
@implementation NSBannerView
+ (double)_heightOfStyle:(unsigned long long)style { (void)style; return 28.0; }
- (id)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) _drawsBackground = YES;
    return self;
}
- (unsigned long long)bannerStyle { return _bannerStyle; }
- (void)setBannerStyle:(unsigned long long)value { if (_bannerStyle != value) { _bannerStyle = value; [self invalidateIntrinsicContentSize]; [self setNeedsLayout:YES]; } }
- (unsigned long long)dividerPosition { return _dividerPosition; }
- (void)setDividerPosition:(unsigned long long)value { _dividerPosition = value; [self setNeedsDisplay:YES]; }
- (NSVisualEffectView *)_blurView { return _gladeBlurView; }
- (long long)scrollPocketCount { return _scrollPocketCount; }
- (void)setScrollPocketCount:(long long)value { _scrollPocketCount = value < 0 ? 0 : value; }
- (void)incrementScrollPocketCount { if (_scrollPocketCount < LLONG_MAX) _scrollPocketCount++; }
- (void)decrementScrollPocketCount { if (_scrollPocketCount > 0) _scrollPocketCount--; }
- (signed char)isContiguousWithTitlebar { return _contiguousWithTitlebar; }
- (void)setContiguousWithTitlebar:(signed char)value { _contiguousWithTitlebar = value != 0; [self setNeedsDisplay:YES]; }
- (signed char)drawsBackground { return _drawsBackground; }
- (void)setDrawsBackground:(signed char)value { _drawsBackground = value != 0; [self setNeedsDisplay:YES]; }
- (signed char)_wantsHardScrollPocket { return NO; }
- (NSSize)intrinsicContentSize { return NSMakeSize(-1.0, [[self class] _heightOfStyle:_bannerStyle]); }
- (void)layout { [super layout]; }
@end
