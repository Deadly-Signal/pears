// SPDX-License-Identifier: MIT
#import <AppKit/NSTabViewControllerSegmentedControlUIProvider.h>

@implementation NSTabViewControllerSegmentedControlUIProvider
@synthesize segmentedControlLocation = _segmentedControlLocation;
@synthesize segmentedControl = _segmentedControl;
@synthesize tabViewController = _tabViewController;
- (void)setUpForTabView:(id)view inContainer:(id)container
{
    (void)view; (void)container;
    // TODO: Install constraints and synchronize tab-item KVO once the private tab container APIs exist.
}
- (void)tearDown { _segmentedControl = nil; }
- (void)selectTabViewItemAtIndex:(NSInteger)index
{
    if (index >= 0 && (NSUInteger)index < (NSUInteger)_segmentedControl.segmentCount)
        _segmentedControl.selectedSegment = index;
}
@end
