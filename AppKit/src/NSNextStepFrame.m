// SPDX-License-Identifier: MIT
#import <AppKit/NSNextStepFrame.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSWindow.h>

@implementation NSNextStepFrame
+ (unsigned long long)_validateStyleMask:(unsigned long long)mask { return mask; }
+ (NSRect)contentRectForFrameRect:(NSRect)rect styleMask:(unsigned long long)mask
{
    // TODO: Replace the fallback titlebar/border metrics only after obtaining
    // authoritative Tahoe NextStep measurements; both conversion methods below
    // intentionally share this standalone geometry.
    double border = (mask & NSWindowStyleMaskTitled) != 0 ? 1.0 : 0.0;
    double titlebar = (mask & NSWindowStyleMaskTitled) != 0 ? 22.0 : 0.0;
    rect.origin.x += border;
    rect.origin.y += border;
    rect.size.width = MAX(0.0, rect.size.width - border * 2.0);
    rect.size.height = MAX(0.0, rect.size.height - border * 2.0 - titlebar);
    return rect;
}
+ (NSRect)frameRectForContentRect:(NSRect)rect styleMask:(unsigned long long)mask
{
    double border = (mask & NSWindowStyleMaskTitled) != 0 ? 1.0 : 0.0;
    rect.origin.x -= border;
    rect.origin.y -= border;
    rect.size.width += border * 2.0;
    rect.size.height += border * 2.0 +
        ((mask & NSWindowStyleMaskTitled) != 0 ? 22.0 : 0.0);
    return rect;
}
- (unsigned long long)styleMask { return styleMask; }
- (void)setStyleMask:(unsigned long long)value
{
    styleMask = value;
    [self setNeedsLayout:YES];
}
- (NSRect)contentRect
{
    return [[self class] contentRectForFrameRect:self.bounds styleMask:styleMask];
}
- (NSRect)titlebarRect
{
    double height = (styleMask & NSWindowStyleMaskTitled) != 0 ? 22.0 : 0.0;
    return NSMakeRect(0.0, MAX(0.0, NSHeight(self.bounds) - height),
                      NSWidth(self.bounds), height);
}
- (void)tile { [self setNeedsLayout:YES]; }
- (void)drawRect:(NSRect)rect
{
    (void)rect;
    [[NSColor windowBackgroundColor] setFill];
    NSRectFill(self.bounds);
}
@end
