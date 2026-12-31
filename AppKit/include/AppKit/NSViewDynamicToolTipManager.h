// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
#import <Foundation/NSGeometry.h>
@class NSView, NSWindow;
@interface NSViewDynamicToolTipManager : NSObject {
@private
    NSView *_view;
    void *_monitorMovementTimerRef;
    CGRect _trackedBounds;
    CGPoint _lastFixedMousePoint;
    CGRect _lastFixedMousePointToolTipRect;
    double _lastFixedMousePointTime;
    double _displayToolTipDelay;
    CGRect _toolTipTrackingRect;
    long long _toolTipTrackingRectTag;
    long long _visibleViewTrackingRectTag;
    unsigned int _trackingAreaAroundMouse:1;
    unsigned int _inQuickToolTipMode:1;
    unsigned int _mouseInsideVisibleTrackingRect:1;
}
@property(readonly) NSView *view;
+ (NSArray *)_dynamicToolTipManagerInstances;
+ (void)_registerDynamicToolTipManagerInstance:(id)instance;
+ (void)_unregisterDynamicToolTipManagerInstance:(id)instance;
+ (void)abortAllToolTips;
- (id)initWithView:(NSView *)view;
- (void)abortToolTip;
- (CGRect)dynamicToolTipRectAtPoint:(CGPoint)point;
- (id)dynamicToolTipStringAtPoint:(CGPoint)point trackingRect:(CGRect *)rect;
- (id)dynamicToolTipRevealoverInfoAtPoint:(CGPoint)point trackingRect:(CGRect *)rect;
- (void)detatchFromView;
- (void)viewDidMoveToWindow;
- (void)viewWillMoveToWindow:(NSWindow *)window;
@end
