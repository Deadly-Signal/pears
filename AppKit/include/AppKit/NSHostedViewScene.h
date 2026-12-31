// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSScene.h>
@class NSView, NSWindow, NSArray;
@interface NSHostedViewScene : NSScene {
@private NSView *view;
@private NSWindow *offscreenWindow;
@private signed char invalid;
@private void *observers;
@private signed char scheduledViewHierarchyUpdate;
}
@property (nonatomic, retain) NSView *view;
@property (nonatomic, retain) NSWindow *offscreenWindow;
@property (nonatomic) signed char invalid;
@property (nonatomic, copy) NSArray *observers;
@property (nonatomic) signed char scheduledViewHierarchyUpdate;
- (void)invalidate;
- (void)_updateAccessibilityChildren;
- (void)scene:(id)scene didUpdateHostHandle:(id)handle;
- (void)scene:(id)scene didUpdateSettings:(id)settings;
- (void)sceneWillInvalidate:(id)scene;
- (void)viewHierarchyDidChange;
@end
