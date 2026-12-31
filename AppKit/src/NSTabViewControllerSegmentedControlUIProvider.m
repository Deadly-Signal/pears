// SPDX-License-Identifier: MIT
#import <AppKit/NSTabViewControllerSegmentedControlUIProvider.h>
#import <AppKit/NSView.h>

@implementation NSTabViewControllerSegmentedControlUIProvider
@synthesize segmentedControlLocation = _segmentedControlLocation;
@synthesize segmentedControl = _segmentedControl;
@synthesize tabViewController = _tabViewController;
- (void)setUpForTabView:(id)view inContainer:(id)container
{
    (void)view;
    if (_segmentedControl == nil)
        _segmentedControl = [[NSSegmentedControl alloc] initWithFrame:NSZeroRect];

    NSArray *items = _tabViewController.tabViewItems;
    _segmentedControl.segmentCount = (NSInteger)items.count;
    for (NSUInteger index = 0; index < items.count; ++index) {
        id item = items[index];
        NSString *label = [item respondsToSelector:@selector(label)] ?
            [item label] : @"";
        [_segmentedControl setLabel:label ?: @"" forSegment:(NSInteger)index];
    }
    NSInteger selected = _tabViewController.selectedTabViewItemIndex;
    _segmentedControl.selectedSegment =
        selected >= 0 && (NSUInteger)selected < items.count ? selected : -1;

    // TODO: Install Tahoe placement constraints and observe tab-item mutations
    // after the constraint API and NSTabViewController change notifications
    // are implemented.
    if ([container isKindOfClass:[NSView class]] &&
        _segmentedControl.superview != container)
        [(NSView *)container addSubview:_segmentedControl];
}
- (void)tearDown
{
    [_segmentedControl removeFromSuperview];
    _segmentedControl = nil;
}
- (void)selectTabViewItemAtIndex:(NSInteger)index
{
    if (index >= 0 && (NSUInteger)index < (NSUInteger)_segmentedControl.segmentCount)
        _segmentedControl.selectedSegment = index;
}
@end
