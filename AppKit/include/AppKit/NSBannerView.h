// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@class NSVisualEffectView;
@interface NSBannerView : NSView {
@private
    unsigned long long _bannerStyle, _dividerPosition;
    NSVisualEffectView *_gladeBlurView;
    id _solariumBlurView, _decorationView;
    signed char _drawsBackground, _contiguousWithTitlebar;
    long long _scrollPocketCount;
}
@property unsigned long long bannerStyle, dividerPosition;
@property (nonatomic, readonly) signed char _wantsHardScrollPocket;
@property (nonatomic, readonly) NSVisualEffectView *_blurView;
@property long long scrollPocketCount;
@property (getter=isContiguousWithTitlebar) signed char contiguousWithTitlebar;
@property signed char drawsBackground;
+ (double)_heightOfStyle:(unsigned long long)style;
- (void)incrementScrollPocketCount;
- (void)decrementScrollPocketCount;
@end
