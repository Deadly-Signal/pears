// SPDX-License-Identifier: MIT
#import <AppKit/NSHostedViewScene.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <objc/runtime.h>
static char PearsHostedSceneObserversKey;
@implementation NSHostedViewScene
- (NSView *)view { return view; }
- (void)setView:(NSView *)value { view = value; [self viewHierarchyDidChange]; }
- (NSWindow *)offscreenWindow { return offscreenWindow; }
- (void)setOffscreenWindow:(NSWindow *)value { offscreenWindow = value; }
- (signed char)invalid { return invalid; }
- (void)setInvalid:(signed char)value { invalid = value; if (value) view = nil; }
- (NSArray *)observers { return objc_getAssociatedObject(self, &PearsHostedSceneObserversKey); }
- (void)setObservers:(NSArray *)value { objc_setAssociatedObject(self, &PearsHostedSceneObserversKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (signed char)scheduledViewHierarchyUpdate { return scheduledViewHierarchyUpdate; }
- (void)setScheduledViewHierarchyUpdate:(signed char)value { scheduledViewHierarchyUpdate = value; }
- (void)invalidate { self.invalid = 1; self.offscreenWindow = nil; self.observers = nil; }
- (void)_updateAccessibilityChildren { /* TODO: Publish hosted accessibility tokens to the scene client. */ }
- (void)scene:(id)scene didUpdateHostHandle:(id)handle { (void)scene; (void)handle; [self viewHierarchyDidChange]; }
- (void)scene:(id)scene didUpdateSettings:(id)settings { (void)scene; (void)settings; [self viewHierarchyDidChange]; }
- (void)sceneWillInvalidate:(id)scene { (void)scene; [self invalidate]; }
- (void)viewHierarchyDidChange { if (!invalid) scheduledViewHierarchyUpdate = 1; }
@end
