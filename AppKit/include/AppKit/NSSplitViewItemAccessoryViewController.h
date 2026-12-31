// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSViewController.h>
#import <Foundation/NSDictionary.h>

@class NSScrollEdgeEffectStyle;
@class NSSplitViewItem;

NS_ASSUME_NONNULL_BEGIN

@interface NSSplitViewItemAccessoryViewController : NSViewController {
@private
    NSView *_documentView;
    id _associatedClipView;
    id _topConstraint;
    id _bottomConstraint;
    id _leadingConstraint;
    id _trailingConstraint;
    id _animator;
    NSDictionary *_animationsDictionary;
    NSScrollEdgeEffectStyle *_preferredScrollEdgeEffectStyle;
    unsigned int _registered:1;
    unsigned int _hidden:1;
    unsigned int _automaticallyAppliesContentInsets:1;
    __weak NSSplitViewItem *_splitViewItem;
}
@property (nonatomic, weak, nullable) NSSplitViewItem *splitViewItem;
@property (nonatomic, readonly) NSView *documentView;
@property (nonatomic, getter=isHidden) signed char hidden;
@property (nonatomic) signed char automaticallyAppliesContentInsets;
@property (nonatomic, retain, nullable) NSScrollEdgeEffectStyle *preferredScrollEdgeEffectStyle;
@property (nonatomic, copy, nullable) NSDictionary *animations;
+ (id)defaultAnimationForKey:(id)key;
- (void)_setHidden:(signed char)hidden animated:(signed char)animated;
- (void)viewWillAppear;
- (void)viewDidAppear;
- (void)viewWillDisappear;
- (void)viewDidDisappear;
@end

NS_ASSUME_NONNULL_END
