// SPDX-License-Identifier: MIT
#import <AppKit/NSViewFocusProxy.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>

@implementation NSViewFocusProxy
- (instancetype)initWithView:(NSView *)view
{
    self = [super init];
    if (self != nil)
        _view = view;
    return self;
}
- (NSView *)view { return _view; }
- (NSRect)bounds { return _view.bounds; }
- (NSRect)frame { return _view.frame; }
- (signed char)isFlipped { return _view.isFlipped ? 1 : 0; }
- (signed char)canBecomeFocused
{
    return [_view acceptsFirstResponder] ? 1 : 0;
}
- (NSArray *)preferredFocusEnvironments
{
    NSArray *children = _view.subviews;
    return children ?: @[];
}
- (NSArray *)focusItemsInRect:(NSRect)rect
{
    NSMutableArray *items = [NSMutableArray array];
    for (NSView *child in _view.subviews) {
        if (NSIntersectsRect(child.frame, rect))
            [items addObject:child];
    }
    return items;
}
@end
