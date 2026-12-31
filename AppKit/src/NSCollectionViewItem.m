// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewItem.h>
#import <objc/runtime.h>

@implementation NSCollectionViewItem
@synthesize view = _view, representedObject = _representedObject;
@synthesize selected = _selected, highlightState = _highlightState;

- (void)loadView
{
    if (_view != nil)
        return;
    Class viewClass = objc_getClass("NSView");
    if (viewClass != Nil)
        _view = [[viewClass alloc] initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 100.0)];
}

- (NSView *)view
{
    if (_view == nil)
        [self loadView];
    return _view;
}

- (void)prepareForReuse
{
    _representedObject = nil;
    _selected = NO;
    _highlightState = 0;
}
@end
