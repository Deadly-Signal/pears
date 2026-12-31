// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSTabViewController.h>
#import <AppKit/NSSegmentedControl.h>
@protocol NSTabViewControllerUIProvider <NSObject>
@required
- (void)setUpForTabView:(id)view inContainer:(id)container;
- (void)tearDown;
@end
@interface NSTabViewControllerSegmentedControlUIProvider : NSObject <NSTabViewControllerUIProvider> {
@private
    NSTabViewController *_tabViewController;
    NSSegmentedControl *_segmentedControl;
    long long _segmentedControlLocation;
}
@property long long segmentedControlLocation;
@property (retain) NSSegmentedControl *segmentedControl;
@property NSTabViewController *tabViewController;
- (void)setUpForTabView:(id)view inContainer:(id)container;
- (void)tearDown;
- (void)selectTabViewItemAtIndex:(NSInteger)index;
@end
