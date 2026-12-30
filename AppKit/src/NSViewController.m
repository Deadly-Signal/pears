// SPDX-License-Identifier: MIT
#import <AppKit/NSViewController.h>
#import <Foundation/NSGeometry.h>

@implementation NSViewController

- (instancetype)init
{
    return [self initWithNibName:nil bundle:nil];
}

- (instancetype)initWithNibName:(NSString *)nibName bundle:(NSBundle *)nibBundle
{
    self = [super init];
    if (self != nil) {
        _nibName = [nibName copy];
        _nibBundle = nibBundle;
    }
    return self;
}

- (id)representedObject { return _representedObject; }
- (void)setRepresentedObject:(id)object { _representedObject = object; }

- (NSString *)nibName { return _nibName; }
- (NSBundle *)nibBundle { return _nibBundle; }

- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)title { _title = [title copy]; }

- (NSView *)view
{
    if (view == nil)
        [self loadViewIfNeeded];
    return view;
}

- (void)setView:(NSView *)newView { view = newView; }
- (void)loadView
{
    if (view != nil)
        return;
    // TODO: Load _nibName from _nibBundle once NSNib is available in the
    // open target. A programmatic empty view keeps the no-nib controller path
    // useful and matches this framework's initial window slice.
    view = [[NSView alloc] initWithFrame:NSZeroRect];
}

- (void)loadViewIfNeeded
{
    if (view == nil)
        [self loadView];
}

- (NSView *)viewIfLoaded { return view; }
- (BOOL)isViewLoaded { return view != nil; }

@end
