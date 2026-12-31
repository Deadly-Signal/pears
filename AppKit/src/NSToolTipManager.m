// SPDX-License-Identifier: MIT
#import <AppKit/NSToolTipManager.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSTimer.h>

@implementation NSToolTipManager
+ (id)sharedToolTipManager {
    static NSToolTipManager *manager;
    @synchronized(self) {
        if (!manager) manager = [[self alloc] init];
    }
    return manager;
}
- (id)init {
    self = [super init];
    if (self) {
        _toolTipsByView = [NSMapTable weakToStrongObjectsMapTable];
        _toolTipDelay = 0.5;
    }
    return self;
}
- (void)dealloc {
    [(__bridge NSTimer *)_toolTipDisplayTimer invalidate];
    [_fadeTimer invalidate];
}
- (void)setInitialToolTipDelay:(double)delay { _toolTipDelay = delay < 0.0 ? 0.0 : delay; }
- (long long)setToolTipForView:(id)view rect:(CGRect)rect owner:(id)owner userData:(void *)data {
    if (!view || !owner) return 0;
    NSToolTip *tip = [[NSToolTip alloc] initWithView:view cell:nil owner:owner ownerIsDisplayDelegate:0 data:data trackingRect:rect string:nil];
    return [self _setTip:tip view:view];
}
- (long long)setToolTipForView:(id)view rect:(CGRect)rect displayDelegate:(id)delegate displayInfo:(id)info {
    if (!view || !delegate) return 0;
    NSToolTip *tip = [[NSToolTip alloc] initWithView:view cell:nil owner:delegate ownerIsDisplayDelegate:1 data:(void *)info trackingRect:rect string:nil];
    return [self _setTip:tip view:view];
}
- (long long)_setTip:(NSToolTip *)tip view:(id)view {
    NSMutableArray *tips = (NSMutableArray *)[_toolTipsByView objectForKey:view];
    if (!tips) { tips = [NSMutableArray array]; [_toolTipsByView setObject:tips forKey:view]; }
    tip.trackingNum = (long long)[tips count] + 1;
    [tips addObject:tip];
    return tip.trackingNum;
}
- (void)removeToolTipForView:(id)view tag:(long long)tag {
    NSMutableArray *tips = (NSMutableArray *)[_toolTipsByView objectForKey:view];
    if (!tips) return;
    for (NSInteger i = (NSInteger)[tips count] - 1; i >= 0; --i)
        if (((NSToolTip *)[tips objectAtIndex:(NSUInteger)i]).trackingNum == tag) [tips removeObjectAtIndex:(NSUInteger)i];
    if ([tips count] == 0) [_toolTipsByView removeObjectForKey:view];
}
- (void)removeAllToolTipsForView:(id)view { if (view) [_toolTipsByView removeObjectForKey:view]; }
- (void)displayToolTip:(NSToolTip *)tip {
    [(__bridge NSTimer *)_toolTipDisplayTimer invalidate];
    _toolTipDisplayTimer = NULL;
    if (tip) _currentDisplayedNormalToolTip = tip;
}
- (void)abortToolTip {
    [(__bridge NSTimer *)_toolTipDisplayTimer invalidate];
    _toolTipDisplayTimer = NULL;
    [_fadeTimer invalidate];
    _fadeTimer = nil;
    _currentDisplayedNormalToolTip = nil;
    _currentDisplayedExpansionToolTip = nil;
}
- (signed char)isNormalToolTipVisible { return _currentDisplayedNormalToolTip != nil; }
- (signed char)isExpansionToolTipVisible { return _currentDisplayedExpansionToolTip != nil; }
@end
