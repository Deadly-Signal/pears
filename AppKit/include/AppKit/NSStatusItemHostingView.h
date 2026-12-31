// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@class NSSceneHostingController;
@protocol NSStatusItemHostingViewDelegate;
@interface NSStatusItemHostingView : NSView {
@private
    id _scene;
    long long _debugClientIdentifier;
    NSSceneHostingController *_hostingController;
    NSRect _offScreenPositioningFrame;
    signed char _disableEvents;
    id _delegate;
}
@property (nonatomic, readonly) id scene;
@property (nonatomic, weak) id delegate;
@property NSRect offScreenPositioningFrame;
@property signed char disableEvents;
- (id)initWithScene:(id)scene;
- (void)activate;
- (void)invalidate;
- (void)setItemViewHostingController:(NSSceneHostingController *)controller;
@end
