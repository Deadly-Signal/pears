// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>

@class NSAppearance;
@class NSView;
@class NSViewController;
@class NSNumber;

typedef long long NSSplitViewItemBehavior;
typedef long long NSSplitViewItemCollapseBehavior;

enum {
    NSSplitViewItemBehaviorDefault = 0,
    NSSplitViewItemBehaviorSidebar = 1,
    NSSplitViewItemBehaviorContentList = 2,
    NSSplitViewItemBehaviorInspector = 3
};

@interface NSSplitViewItem : NSObject {
@private
    NSViewController *_viewController;
    float _holdingPriority;
    id _overrideHoldingPriority;
    id _animator;
    id _animationsDictionary;
    long long _currentAnimationCount;
    double _minimumThickness;
    double _maximumThickness;
    double _automaticMaximumThickness;
    double _preferredThicknessFraction;
    long long _behavior;
    long long _collapseBehavior;
    NSAppearance *_appearance;
    long long _titlebarSeparatorStyle;
    id _legacyAccessoryViewController;
    NSMutableArray *_topAlignedAccessoryViewControllers;
    NSMutableArray *_bottomAlignedAccessoryViewControllers;
    id _wrapperView;
    struct {
        unsigned int collapsed : 1;
        unsigned int canCollapse : 1;
        unsigned int isOverlaid : 1;
        unsigned int automaticallyAdjustsSafeAreaInsets : 1;
        unsigned int isPeeking : 1;
        unsigned int revealsOnEdgeHoverInFullscreen : 1;
        unsigned int springLoaded : 1;
        unsigned int forceWithinWindowBlending : 1;
        unsigned int prefersCollapsesToOverlay : 1;
        unsigned int hasUserSetSize : 1;
        unsigned int canCollapseFromWindowResize : 1;
        unsigned int hasBaseVibrancyEffect : 1;
        unsigned int allowsFullHeightLayout : 1;
        unsigned int wantsFloatingAppearance : 1;
    } _flags;
}

+ (instancetype)splitViewItemWithViewController:(NSViewController *)controller;
+ (instancetype)sidebarWithViewController:(NSViewController *)controller;
+ (instancetype)contentListWithViewController:(NSViewController *)controller;
+ (instancetype)inspectorWithViewController:(NSViewController *)controller;

@property (nonatomic, retain) NSAppearance *appearance;
@property (nonatomic, readonly) NSAppearance *effectiveAppearance;
@property (nonatomic) signed char wantsFloatingAppearance;
@property (nonatomic, retain) NSView *accessoryView;
@property (nonatomic, readonly) NSSplitViewItemBehavior behavior;
@property (nonatomic, retain) NSViewController *viewController;
@property (nonatomic, getter=isCollapsed) signed char collapsed;
@property (nonatomic) signed char canCollapse;
@property (nonatomic) long long collapseBehavior;
@property (nonatomic) double minimumThickness;
@property (nonatomic) double maximumThickness;
@property (nonatomic) double preferredThicknessFraction;
@property (nonatomic) float holdingPriority;
@property (nonatomic) double automaticMaximumThickness;
@property (nonatomic, getter=isSpringLoaded) signed char springLoaded;
@property (nonatomic) signed char canCollapseFromWindowResize;
@property (nonatomic) signed char allowsFullHeightLayout;
@property (nonatomic) long long titlebarSeparatorStyle;
@property (nonatomic) signed char automaticallyAdjustsSafeAreaInsets;
@property (nonatomic, copy) NSArray *topAlignedAccessoryViewControllers;
@property (nonatomic, copy) NSArray *bottomAlignedAccessoryViewControllers;
@property (nonatomic, copy) NSDictionary *animations;
@property (nonatomic, getter=isOverlaid) signed char overlaid;
@property (nonatomic, getter=isSidebar) signed char sidebar;
@property (nonatomic) signed char revealsOnEdgeHoverInFullscreen;
@property (nonatomic) signed char prefersPreservingSiblingSizesOnCollapse;

- (void)setMinimumSize:(double)size;
- (double)minimumSize;
- (void)setMaximumSize:(double)size;
- (double)maximumSize;
- (void)setAutomaticMaximumSize:(double)size;
- (double)automaticMaximumSize;
- (void)setPreferredSizeRatio:(double)ratio;
- (double)preferredSizeRatio;
- (void)addTopAlignedAccessoryViewController:(id)controller;
- (void)addBottomAlignedAccessoryViewController:(id)controller;
- (void)insertTopAlignedAccessoryViewController:(id)controller
                                         atIndex:(long long)index;
- (void)insertBottomAlignedAccessoryViewController:(id)controller
                                            atIndex:(long long)index;
- (void)removeTopAlignedAccessoryViewControllerAtIndex:(long long)index;
- (void)removeBottomAlignedAccessoryViewControllerAtIndex:(long long)index;
- (NSNumber *)_overrideHoldingPriority;
- (void)_setOverrideHoldingPriority:(NSNumber *)priority;
- (float)_effectiveHoldingPriority;
- (signed char)_isEffectivelyCollapsed;
- (void)_didChangeCollapsed;
- (signed char)isAnimating;
- (void)_markAnimationStart;
- (void)_markAnimationEnd;

@end
