// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSBannerView;

@interface NSNavBannerView : NSView {
@private
    NSBannerView *_bannerView;
    long long _bannerType;
}
@property long long bannerType;
- (void)_commonInit;
- (unsigned long long)_currentBannerStyle;
- (unsigned long long)_vibrantBlendingStyleForSubtree;
- (id)_preferredAppearance;
- (NSSize)intrinsicContentSize;
@end
