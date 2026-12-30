// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>
#import <AppKit/NSTabView.h>
#import <AppKit/NSTabViewItem.h>
#import <AppKit/NSToolbar.h>
#import <Foundation/NSArray.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSTabViewController : NSViewController <NSTabViewDelegate, NSToolbarDelegate> {
@private
    NSTabView *_tabView;
    id _tabViewControllerPrivateData;
    struct {
        unsigned int _changingSelection : 1;
        unsigned int _addingInitialTabViewItems : 1;
        unsigned int _tabBarIsDrivingTabMove : 1;
        unsigned int __extra : 29;
    } _tabViewControllerFlags;
}

@property (nonatomic) long long tabStyle;
@property (nonatomic, retain, nullable) NSTabView *tabView;
@property (nonatomic) unsigned long long transitionOptions;
@property (nonatomic) signed char canPropagateSelectedChildViewControllerTitle;
@property (nonatomic, copy) NSArray<NSTabViewItem *> *tabViewItems;
@property (nonatomic) long long selectedTabViewItemIndex;
@property (nonatomic, readonly) NSViewController * _Nullable selectedChildViewController;

+ (unsigned long long)defaultTransitionOptions;

- (void)addTabViewItem:(NSTabViewItem *)item;
- (void)insertTabViewItem:(NSTabViewItem *)item atIndex:(long long)index;
- (void)moveTabViewItem:(NSTabViewItem *)item toIndex:(long long)index;
- (void)removeTabViewItem:(NSTabViewItem *)item;
- (nullable NSTabViewItem *)tabViewItemForViewController:
    (NSViewController *)controller;
- (void)insertChildViewController:(NSViewController *)controller
                          atIndex:(long long)index;
- (void)removeChildViewControllerAtIndex:(long long)index;
- (void)setChildViewControllers:(NSArray<NSViewController *> *)controllers;
- (void)loadView;
@end

NS_ASSUME_NONNULL_END
