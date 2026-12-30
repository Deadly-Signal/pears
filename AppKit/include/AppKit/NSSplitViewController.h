// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>
#import <AppKit/NSSplitView.h>
#import <Foundation/NSArray.h>

@class NSSplitViewItem;

@interface NSSplitViewController : NSViewController <NSSplitViewDelegate> {
@private
    NSSplitView *_splitView;
    NSMutableArray *_splitViewItems;
    double _minimumThicknessForInlineSidebars;
    id _localEdgeHoverEventMonitor;
    id _globalEdgeHoverEventMonitor;
    unsigned long long _liveResizeCounter;
    struct {
        unsigned int hidesFirstDivider : 1;
        unsigned int hidesLastDivider : 1;
        unsigned int settingSplitViewItems : 1;
        unsigned int hasItemToEdgeReveal : 1;
        unsigned int considersWindowMinSizeWhenGrowing : 1;
        unsigned int reserved : 27;
    } _flags;
}

@property (nonatomic) signed char considersWindowMinSizeWhenGrowing;
@property (nonatomic, retain) NSSplitView *splitView;
@property (nonatomic, copy) NSArray *splitViewItems;
@property (nonatomic) double minimumThicknessForInlineSidebars;
@property (nonatomic, readonly) double minimumSizeForInlineSidebars;
@property (nonatomic) signed char hidesFirstDivider;
@property (nonatomic) signed char hidesLastDivider;

- (NSSplitViewItem *)splitViewItemForViewController:(NSViewController *)controller;
- (void)addSplitViewItem:(NSSplitViewItem *)item;
- (void)insertSplitViewItem:(NSSplitViewItem *)item atIndex:(long long)index;
- (void)removeSplitViewItem:(NSSplitViewItem *)item;
- (void)setMinimumSizeForInlineSidebars:(double)size;
- (void)insertChildViewController:(NSViewController *)controller
                          atIndex:(long long)index;
- (void)removeChildViewControllerAtIndex:(long long)index;
- (signed char)splitView:(NSSplitView *)splitView
    canCollapseSubview:(NSView *)subview;
- (signed char)splitView:(NSSplitView *)splitView
    shouldCollapseSubview:(NSView *)subview
    forDoubleClickOnDividerAt:(long long)index;
- (signed char)splitView:(NSSplitView *)splitView
    doubleClickedOnDividerAtIndex:(long long)index;
- (signed char)splitView:(NSSplitView *)splitView
    shouldHideDividerAtIndex:(long long)index;
- (float)splitView:(NSSplitView *)splitView
    holdingPriorityForViewAtIndex:(long long)index;
- (void)loadView;
- (double)splitView:(NSSplitView *)splitView
    constrainMinCoordinate:(double)minimum ofSubviewAt:(long long)index;
- (double)splitView:(NSSplitView *)splitView
    constrainMaxCoordinate:(double)maximum ofSubviewAt:(long long)index;
@end
