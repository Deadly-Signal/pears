// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowFocusProxy.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>

@implementation NSWindowFocusProxy
- (instancetype)initWithWindow:(NSWindow *)window
{
    self = [super init];
    if (self != nil)
        _window = window;
    return self;
}
- (NSWindow *)window { return _window; }
- (NSRect)bounds { return _window.frame; }
- (NSArray *)preferredFocusEnvironments
{
    NSView *content = _window.contentView;
    return content == nil ? @[] : @[content];
}
- (NSArray *)focusItemsInRect:(NSRect)rect
{
    NSView *content = _window.contentView;
    if (content == nil || !NSIntersectsRect(content.frame, rect))
        return @[];
    return @[content];
}
@end
