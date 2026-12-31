// SPDX-License-Identifier: MIT
#import <AppKit/NSViewDynamicToolTipManager.h>

static NSMutableArray *NSToolTipManagerInstances;

@implementation NSViewDynamicToolTipManager
+ (NSArray *)_dynamicToolTipManagerInstances {
    @synchronized(self) { return [NSToolTipManagerInstances copy] ?: [NSArray array]; }
}
+ (void)_registerDynamicToolTipManagerInstance:(id)instance {
    if (!instance) return;
    @synchronized(self) {
        if (!NSToolTipManagerInstances) NSToolTipManagerInstances = [[NSMutableArray alloc] init];
        if (![NSToolTipManagerInstances containsObject:instance]) [NSToolTipManagerInstances addObject:instance];
    }
}
+ (void)_unregisterDynamicToolTipManagerInstance:(id)instance {
    @synchronized(self) { [NSToolTipManagerInstances removeObject:instance]; }
}
+ (void)abortAllToolTips {
    for (NSViewDynamicToolTipManager *manager in [self _dynamicToolTipManagerInstances]) [manager abortToolTip];
}
- (id)initWithView:(NSView *)view {
    self = [super init];
    if (self) {
        _view = view;
        _displayToolTipDelay = 0.5;
        [[self class] _registerDynamicToolTipManagerInstance:self];
    }
    return self;
}
- (void)dealloc { [[self class] _unregisterDynamicToolTipManagerInstance:self]; }
- (NSView *)view { return _view; }
- (CGRect)dynamicToolTipRectAtPoint:(CGPoint)point {
    return CGRectContainsPoint(_trackedBounds, point) ? _trackedBounds : CGRectZero;
}
- (id)dynamicToolTipStringAtPoint:(CGPoint)point trackingRect:(CGRect *)rect {
    if (rect) *rect = [self dynamicToolTipRectAtPoint:point];
    return nil;
}
- (id)dynamicToolTipRevealoverInfoAtPoint:(CGPoint)point trackingRect:(CGRect *)rect {
    (void)point;
    if (rect) *rect = CGRectZero;
    return nil;
}
- (void)abortToolTip { _mouseInsideVisibleTrackingRect = 0; }
- (void)detatchFromView { _view = nil; [self abortToolTip]; }
- (void)viewDidMoveToWindow { _trackedBounds = CGRectZero; }
- (void)viewWillMoveToWindow:(NSWindow *)window { (void)window; [self abortToolTip]; }
@end
