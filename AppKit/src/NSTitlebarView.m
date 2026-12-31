// SPDX-License-Identifier: MIT
#import <AppKit/NSTitlebarView.h>

@implementation NSTitlebarView
- (BOOL)isTransparent { return _transparent != 0; }
- (void)setTransparent:(BOOL)value
{
    _transparent = value != NO;
    [self setNeedsDisplay:YES];
}
- (NSThemeFrame *)associatedThemeFrame { return _associatedThemeFrame; }
- (void)setAssociatedThemeFrame:(NSThemeFrame *)value { _associatedThemeFrame = value; }
- (BOOL)hasSidebar { return _hasSidebar != 0; }
- (void)setHasSidebar:(BOOL)value { _hasSidebar = value != NO; [self setNeedsLayout:YES]; }
- (BOOL)hasTrailingSidebar { return _hasTrailingSidebar != 0; }
- (void)setHasTrailingSidebar:(BOOL)value { _hasTrailingSidebar = value != NO; [self setNeedsLayout:YES]; }
- (NSInteger)blendingMode { return _blendingMode; }
- (void)setBlendingMode:(NSInteger)value { _blendingMode = value; [self setNeedsDisplay:YES]; }
- (NSString *)titleGroupName { return _titleGroupName; }
- (void)setTitleGroupName:(NSString *)value { _titleGroupName = [value copy]; [self setNeedsLayout:YES]; }
- (void)layout
{
    [super layout];
    // TODO: Lay out section backgrounds once Tahoe's private group metrics and
    // ownership rules are exposed; owner-provided frames remain authoritative.
}
- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self setNeedsLayout:YES];
}
@end
