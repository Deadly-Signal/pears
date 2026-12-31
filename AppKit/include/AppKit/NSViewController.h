// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSResponder.h>
#import <AppKit/NSView.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSArray;
@class NSPointerArray;
@class NSStoryboard;

@interface NSViewController : NSResponder {
@private
    NSString *_nibName;
    NSBundle *_nibBundle;
    id _representedObject;
    NSString *_title;
    NSView *view;
    NSArray *_topLevelObjects;
    NSPointerArray *_editors;
    id _autounbinder;
    NSString *_designNibBundleIdentifier;
    id __privateData;
    unsigned int _viewIsAppearing : 1;
    unsigned int _delayViewDidAppear : 1;
    unsigned int _isContentViewController : 1;
    unsigned int _shouldDirtyLayoutOnSizeChanges : 1;
    unsigned int _hasObservationTrackingDictionary : 1;
    unsigned int _reserved : 27;
}

- (instancetype)initWithNibName:(NSString *)nibName bundle:(NSBundle *)nibBundle;
@property (nonatomic, readonly, copy) NSString *nibName;
@property (nonatomic, readonly, retain) NSBundle *nibBundle;
@property (nonatomic, retain) id representedObject;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, retain) NSView *view;
@property (nonatomic, readonly) NSView *viewIfLoaded;
@property (nonatomic, readonly, getter=isViewLoaded) BOOL viewLoaded;
@property (nonatomic) NSSize preferredContentSize;
@property (nonatomic, readonly) NSSize minimumSize;
@property (nonatomic, readonly) NSSize maximumSize;
@property (nonatomic, readonly) NSViewController *parentViewController;
@property (nonatomic, readonly, copy) NSArray<NSViewController *> *childViewControllers;
- (void)addChildViewController:(NSViewController *)childController;
- (void)insertChildViewController:(NSViewController *)childController atIndex:(NSInteger)index;
- (void)moveChildViewControllerAtIndex:(NSInteger)index toIndex:(NSInteger)newIndex;
- (void)removeChildViewControllerAtIndex:(NSInteger)index;
- (void)removeFromParentViewController;
- (void)setChildViewControllers:(NSArray<NSViewController *> *)controllers;
- (void)willMoveToParentViewController:(NSViewController *)parent;
- (void)didMoveToParentViewController:(NSViewController *)parent;
- (void)loadView;
- (void)loadViewIfNeeded;
- (void)viewDidLoad;
- (void)beginAppearanceTransition:(BOOL)isAppearing;
- (void)endAppearanceTransition;
- (void)viewWillAppear;
- (void)viewDidAppear;
- (void)viewWillDisappear;
- (void)viewDidDisappear;
- (void)preferredContentSizeDidChangeForViewController:(NSViewController *)controller;
- (void)childViewControllerDidChangePreferredContentSize:(NSViewController *)childController;
- (void)presentedViewControllerDidChangePreferredContentSize:(NSViewController *)controller;
- (void)presentViewController:(NSViewController *)controller animator:(id)animator;
- (void)dismissViewController:(NSViewController *)controller;
- (void)dismissController:(NSViewController *)controller;
- (void)transitionFromViewController:(NSViewController *)fromController
                    toViewController:(NSViewController *)toController
                             options:(NSUInteger)options
                   completionHandler:(void (^)(void))completion;
- (void)prepareForSegue:(id)segue sender:(id)sender;
- (BOOL)shouldPerformSegueWithIdentifier:(NSString *)identifier sender:(id)sender;
- (void)performSegueWithIdentifier:(NSString *)identifier sender:(id)sender;
- (void)performSegue:(id)segue sender:(id)sender;
- (NSStoryboard *)storyboard;
- (void)_removePresentedViewController:(NSViewController *)controller;
- (NSArray<NSViewController *> *)presentedViewControllers;
- (NSViewController *)presentingViewController;
@end
