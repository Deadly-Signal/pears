// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSGeometry.h>

@class NSDictionary;
@class NSString;
@class NSView;
@class NSViewController;
@class NSMutableArray;
@class NSMutableDictionary;

@protocol NSPageControllerDelegate
@optional
- (NSRect)pageController:(id)pageController
    frameForRepresentedObject:(id)object;
- (void)pageController:(id)pageController
    willTransitionToObject:(id)object;
- (NSString *)pageController:(id)pageController
    identifierForRepresentedObject:(id)object;
- (NSViewController *)pageController:(id)pageController
    viewControllerForIdentifier:(NSString *)identifier;
- (void)pageController:(id)pageController
    prepareViewController:(NSViewController *)controller
    withObject:(id)object;
- (void)pageController:(id)pageController
    didTransitionToObject:(id)object;
- (void)pageController:(id)pageController willSelectObject:(id)object;
- (void)pageController:(id)pageController didSelectObject:(id)object;
- (void)pageController:(id)pageController
    willLiveTransitionToObject:(id)object
    direction:(long long)direction;
- (void)pageController:(id)pageController
    didLiveTransitionToObject:(id)object
    direction:(long long)direction;
@end

@interface NSPageController : NSViewController {
@private
    NSView *_contentView;
    NSViewController *_selectedViewController;
    NSString *_currentIdentifier;
    long long _transitionStyle;
    id<NSPageControllerDelegate> _delegate;
    long long _selectedIndex;
    NSMutableArray *_arrangedObjects;
    NSMutableArray *_snapshots;
    struct {
        unsigned int delegateRespondsToIdentifierForRepresentedObject : 1;
        unsigned int delegateRespondsToViewControllerForIdentifier : 1;
        unsigned int delegateRespondsToFrameForRepresentedObject : 1;
        unsigned int delegateRespondsToPrepareView : 1;
        unsigned int delegateRespondsToDidTransition : 1;
        unsigned int delegateRespondsToWillLiveTransition : 1;
        unsigned int delegateRespondsToDidLiveTransition : 1;
        unsigned int delegateReserved : 1;
        unsigned int reserved : 24;
    } _pcDelegateFlags;
    struct {
        unsigned int templateCacheIsInvalid : 1;
        unsigned int private1 : 1;
        unsigned int private2 : 1;
        unsigned int inSwipeGesture : 1;
        unsigned int reserved : 28;
    } _pcFlags;
    char *_cancelAnimation;
    NSMutableDictionary *_reuseQueue;
    NSMutableDictionary *_templateCache;
    NSView *_transitionView;
    id _animator;
    NSDictionary *_animationsDictionary;
    id _private;
}

@property (nonatomic, copy) NSString *currentIdentifier;
@property (nonatomic, retain) NSView *contentView;
@property (nonatomic, retain) NSViewController *selectedViewController;
@property (nonatomic, assign) id<NSPageControllerDelegate> delegate;
@property (nonatomic) long long transitionStyle;
@property (nonatomic, copy) NSArray *arrangedObjects;
@property (nonatomic) long long selectedIndex;
@property (nonatomic, copy) NSDictionary *animations;

- (void)navigateBack:(id)sender;
- (void)navigateForward:(id)sender;
- (void)navigateForwardToObject:(id)object;
- (void)removeForwardNavigableObjects;
- (void)completeTransition;
- (void)takeSelectedIndexFrom:(id)sender;
- (BOOL)validateUserInterfaceItem:(id)item;
- (BOOL)wantsScrollEventsForSwipeTrackingOnAxis:(long long)axis;
- (void)scrollWheel:(id)event;
- (BOOL)dontCacheViewControllers;
- (void)setDontCacheViewControllers:(BOOL)value;
- (void)hideTransitionView;
- (void)_animateView:(NSView *)source frame:(NSRect)sourceFrame
               toView:(NSView *)destination frame:(NSRect)destinationFrame
           direction:(long long)direction;
- (id)animator;
- (id)animationForKey:(NSString *)key;
+ (id)defaultAnimationForKey:(NSString *)key;
+ (void)_performWithoutAnimation:(void (^)(void))animation;
@end
