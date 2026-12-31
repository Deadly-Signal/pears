// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSSceneHostingController, NSLayoutConstraint;

@interface NSSceneHostingView : NSView {
@private
    signed char useEventMask;
    NSPoint overrideScreenPoint;
    id scene;
    void *controller;
    void *windowObservers;
    id layerHost;
    NSLayoutConstraint *widthConstraint;
    NSLayoutConstraint *heightConstraint;
    void *accessibilityUnorderedChildren;
    void *accessibilityHorizontalOrderedChildren;
}
@property (nonatomic) signed char useEventMask;
@property (nonatomic) NSPoint overrideScreenPoint;
@property (nonatomic, readonly) id scene;
@property (nonatomic, weak) NSSceneHostingController *controller;
@property (nonatomic, copy) NSArray *windowObservers;
@property (nonatomic, readonly) id layerHost;
@property (nonatomic, retain) NSLayoutConstraint *widthConstraint;
@property (nonatomic, retain) NSLayoutConstraint *heightConstraint;
@property (nonatomic, copy) NSArray *accessibilityUnorderedChildren;
@property (nonatomic, copy) NSArray *accessibilityHorizontalOrderedChildren;
- (id)initWithScene:(id)scene;
- (void)activate;
@end

