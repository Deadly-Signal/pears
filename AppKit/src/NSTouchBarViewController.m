// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarViewController.h>
#import <AppKit/NSTouchBarView.h>
#import <AppKit/NSTouchBar.h>

@implementation NSTouchBarViewController
- (instancetype)initWithNibName:(NSString *)name bundle:(NSBundle *)bundle {
    if ((self = [super initWithNibName:name bundle:bundle])) {
        _touchBars = @[];
        _observedBars = [[NSMutableSet alloc] init];
        _groupItems = [[NSMutableArray alloc] init];
    }
    return self;
}
- (void)loadView {
    _touchBarView = [[NSTouchBarView alloc] initWithFrame:NSZeroRect];
    self.view = _touchBarView;
}
- (NSArray *)touchBars { return _touchBars; }
- (void)setTouchBars:(NSArray *)bars {
    _touchBars = [bars copy] ?: @[];
    _needsUpdateTree = 1;
    if (_touchBarView != nil) _touchBarView.touchBars = _touchBars;
}
- (NSTouchBarView *)touchBarView { [self loadViewIfNeeded]; return _touchBarView; }
- (NSTouchBarItem *)escapeKeyReplacementItem { return _escapeKeyReplacementItem; }
- (void)forceUpdateTree {
    _needsUpdateTree = 0;
    if (_touchBarView != nil) _touchBarView.touchBars = _touchBars;
}
- (void)viewWillLayout { [self forceUpdateTree]; [_touchBarView setNeedsLayout:YES]; }
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(id)change context:(void *)context {
    (void)path; (void)object; (void)change; (void)context;
    _needsUpdateTree = 1;
    [_touchBarView setNeedsLayout:YES];
}
@end
