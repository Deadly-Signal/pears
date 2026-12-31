// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitViewItemAccessoryViewController.h>

@implementation NSSplitViewItemAccessoryViewController

+ (id)defaultAnimationForKey:(id)key
{
    (void)key;
    return nil;
}

- (NSView *)view
{
    if (self.viewIfLoaded == nil) {
        NSView *view = [[NSView alloc] initWithFrame:NSZeroRect];
        self.view = view;
    }
    return [super view];
}

- (void)setView:(NSView *)view
{
    [super setView:view];
    _documentView = view;
}

- (NSView *)documentView
{
    return _documentView != nil ? _documentView : self.view;
}

- (NSSplitViewItem *)splitViewItem { return _splitViewItem; }
- (void)setSplitViewItem:(NSSplitViewItem *)item { _splitViewItem = item; }
- (signed char)isHidden { return _hidden; }
- (void)setHidden:(signed char)value { [self _setHidden:value animated:NO]; }
- (void)_setHidden:(signed char)value animated:(signed char)animated
{
    // The split-view owner is responsible for animating accessory layout;
    // this controller applies its own visibility state immediately.
    (void)animated;
    _hidden = value != 0;
    [self.view setHidden:value != 0];
}
- (signed char)automaticallyAppliesContentInsets
{
    return _automaticallyAppliesContentInsets;
}
- (void)setAutomaticallyAppliesContentInsets:(signed char)value
{
    _automaticallyAppliesContentInsets = value != 0;
}
- (NSScrollEdgeEffectStyle *)preferredScrollEdgeEffectStyle
{
    return _preferredScrollEdgeEffectStyle;
}
- (void)setPreferredScrollEdgeEffectStyle:(NSScrollEdgeEffectStyle *)style
{
    _preferredScrollEdgeEffectStyle = style;
}
- (NSDictionary *)animations { return _animationsDictionary; }
- (void)setAnimations:(NSDictionary *)animations
{
    _animationsDictionary = [animations copy];
}
- (id)animationForKey:(id)key { return _animationsDictionary[key]; }
- (void)viewWillAppear { [super viewWillAppear]; }
- (void)viewDidAppear { [super viewDidAppear]; }
- (void)viewWillDisappear { [super viewWillDisappear]; }
- (void)viewDidDisappear { [super viewDidDisappear]; }

@end
