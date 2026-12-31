// SPDX-License-Identifier: MIT
#import <AppKit/NSNavBannerView.h>
#import <AppKit/NSColor.h>
#import <objc/runtime.h>

@implementation NSNavBannerView
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) [self _commonInit];
    return self;
}
- (void)_commonInit
{
    self.wantsLayer = YES;
}
- (instancetype)initWithCoder:(id)coder
{
    self = [self initWithFrame:NSZeroRect];
    if (self != nil) [self _commonInit];
    return self;
}
- (long long)bannerType { return _bannerType; }
- (void)setBannerType:(long long)type
{
    _bannerType = type;
    [self setNeedsDisplay:YES];
}
- (unsigned long long)_currentBannerStyle { return (unsigned long long)MAX(_bannerType, 0); }
- (unsigned long long)_vibrantBlendingStyleForSubtree { return 0; }
- (id)_preferredAppearance { return nil; }
- (NSSize)intrinsicContentSize
{
    NSSize size = self.frame.size;
    if (size.height <= 0.0) size.height = 28.0;
    return size;
}
- (void)encodeWithCoder:(id)coder
{
    [coder encodeInt64:_bannerType forKey:@"bannerType"];
}
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    [super drawRect:dirtyRect];
    // The transparent view is the standalone fallback.
    // TODO: Add Tahoe's private banner material and icon resources when the
    // navigation UI backend is available.
}
@end
