// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>

@class NSClipView;
@class NSTitlebarSeparatorView;

typedef NS_ENUM(NSInteger, NSLayoutAttribute) {
    NSLayoutAttributeBottom = 4,
    NSLayoutAttributeTop = 3
};

@interface NSTitlebarAccessoryViewController : NSViewController {
@private
    NSInteger _layoutAttribute;
    double _fullScreenMinHeight;
    NSClipView *_containingClipView;
    NSTitlebarSeparatorView *_separatorView;
    double _revealAmount;
    signed char _inFullScreen;
    signed char _isToolbarAccessoryView;
    signed char _allowsAutomaticSeparator;
    signed char _automaticallyAdjustsSize;
    id _preferredScrollEdgeEffectStyle;
    NSInteger _updateCount;
    unsigned int _hidden : 1;
    unsigned int _unusedTVC2 : 1;
    unsigned int _updatingFrame : 1;
    unsigned int _registered : 1;
    unsigned int _reservedTVC : 28;
    id _animationData;
    double _visibleAmount;
}
@property(nonatomic) NSLayoutAttribute layoutAttribute;
@property(nonatomic) double fullScreenMinHeight;
@property(nonatomic, getter=isHidden) BOOL hidden;
- (void)viewWillAppear;
- (void)viewDidAppear;
- (void)viewWillDisappear;
- (void)viewDidDisappear;
@end
