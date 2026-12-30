// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>
#import <AppKit/NSTabView.h>
#import <AppKit/NSTabViewItem.h>
#import <Foundation/NSArray.h>

@interface NSTabViewController : NSViewController <NSTabViewDelegate> {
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
@property (nonatomic, retain) NSTabView *tabView;
@property (nonatomic) unsigned long long transitionOptions;
@property (nonatomic) signed char canPropagateSelectedChildViewControllerTitle;
@property (nonatomic, copy) NSArray<NSTabViewItem *> *tabViewItems;
@property (nonatomic) long long selectedTabViewItemIndex;

- (void)addTabViewItem:(NSTabViewItem *)item;
- (void)insertTabViewItem:(NSTabViewItem *)item atIndex:(long long)index;
- (void)moveTabViewItem:(NSTabViewItem *)item toIndex:(long long)index;
- (void)removeTabViewItem:(NSTabViewItem *)item;
- (NSTabViewItem *)tabViewItemForViewController:
    (NSViewController *)controller;
- (void)insertChildViewController:(NSViewController *)controller
                          atIndex:(long long)index;
- (void)removeChildViewControllerAtIndex:(long long)index;
- (void)setChildViewControllers:(NSArray<NSViewController *> *)controllers;
- (void)loadView;
@end
