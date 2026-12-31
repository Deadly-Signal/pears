// SPDX-License-Identifier: MIT
#import <AppKit/NSThemeFrame.h>
#import <AppKit/NSTitlebarView.h>
#import <AppKit/NSWindow.h>

@implementation NSThemeFrame
- (NSTitlebarView *)titlebarView { return _titlebarView; }
- (NSRect)titlebarRect
{
    if (_titlebarView != nil)
        return _titlebarView.frame;
    return [super titlebarRect];
}
- (void)tile
{
    [super tile];
    if (_titlebarView == nil)
        return;
    NSRect bounds = self.bounds;
    double height = MIN(28.0, NSHeight(bounds));
    _titlebarView.frame = NSMakeRect(0.0, NSHeight(bounds) - height,
                                     NSWidth(bounds), height);
}
- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self tile];
}
- (void)drawRect:(NSRect)rect
{
    // TODO: WindowServer titlebar materials, traffic-light assets, and native
    // rounded decoration paths are unavailable; retain superclass drawing.
    [super drawRect:rect];
}
@end
