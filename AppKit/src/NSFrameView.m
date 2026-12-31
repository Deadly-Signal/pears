// SPDX-License-Identifier: MIT
#import <AppKit/NSFrameView.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSWindow.h>

static double NSFrameBorderWidth(unsigned long long mask)
{
    // Keep geometry deterministic until WindowServer supplies live decoration
    // metrics; titled windows use the measured one-point frame edge.
    return (mask & NSWindowStyleMaskTitled) != 0 ? 1.0 : 0.0;
}

static double NSFrameTitlebarHeight(unsigned long long mask)
{
    // This is the base frame metric. WindowServer-dependent toolbar and HUD
    // variants remain outside this local geometry fallback.
    return (mask & NSWindowStyleMaskTitled) != 0 ? 28.0 : 0.0;
}

@implementation NSFrameView
+ (unsigned long long)_validateStyleMask:(unsigned long long)mask { return mask; }
+ (NSRect)contentRectForFrameRect:(NSRect)rect styleMask:(unsigned long long)mask
{
    double border = NSFrameBorderWidth(mask);
    double titlebar = NSFrameTitlebarHeight(mask);
    rect.origin.x += border;
    rect.origin.y += border;
    rect.size.width = MAX(0.0, rect.size.width - border * 2.0);
    rect.size.height = MAX(0.0, rect.size.height - border * 2.0 - titlebar);
    return rect;
}
+ (NSRect)frameRectForContentRect:(NSRect)rect styleMask:(unsigned long long)mask
{
    double border = NSFrameBorderWidth(mask);
    rect.origin.x -= border;
    rect.origin.y -= border;
    rect.size.width += border * 2.0;
    rect.size.height += border * 2.0 + NSFrameTitlebarHeight(mask);
    return rect;
}
+ (NSSize)minContentSizeForMinFrameSize:(NSSize)size styleMask:(unsigned long long)mask
{
    double border = NSFrameBorderWidth(mask);
    return NSMakeSize(MAX(0.0, size.width - border * 2.0),
                      MAX(0.0, size.height - border * 2.0 -
                           NSFrameTitlebarHeight(mask)));
}
+ (NSSize)minFrameSizeForMinContentSize:(NSSize)size styleMask:(unsigned long long)mask
{
    return NSMakeSize(size.width, size.height + NSFrameTitlebarHeight(mask) +
                      NSFrameBorderWidth(mask) * 2.0);
}
+ (double)minFrameWidthWithTitle:(NSString *)title styleMask:(unsigned long long)mask
{
    (void)title;
    (void)mask;
    return 80.0;
}
- (unsigned long long)styleMask { return styleMask; }
- (void)setStyleMask:(unsigned long long)value
{
    if (styleMask == value)
        return;
    styleMask = value;
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value
{
    if (_title == value || [_title isEqualToString:value])
        return;
    _title = [value copy];
    [self setNeedsDisplay:YES];
}
- (NSString *)subtitle { return _subtitle; }
- (void)setSubtitle:(NSString *)value
{
    if (_subtitle == value || [_subtitle isEqualToString:value])
        return;
    _subtitle = [value copy];
    [self setNeedsDisplay:YES];
}
- (NSRect)contentRect
{
    return [[self class] contentRectForFrameRect:self.bounds styleMask:styleMask];
}
- (NSRect)titlebarRect
{
    NSRect bounds = self.bounds;
    double height = NSFrameTitlebarHeight(styleMask);
    return NSMakeRect(0.0, MAX(0.0, NSMaxY(bounds) - height), NSWidth(bounds), height);
}
- (void)drawRect:(NSRect)rect
{
    (void)rect;
    [[NSColor windowBackgroundColor] setFill];
    NSRectFill(self.bounds);
}
- (void)tile { [self setNeedsLayout:YES]; }
@end
