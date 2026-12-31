// SPDX-License-Identifier: MIT
#import <AppKit/NSToolTipManager.h>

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
        // TODO: Replace strong-key fallback with the runtime NSMapTable weak-key behavior.
        _toolTipsByView = (NSMapTable *)[[NSMutableDictionary alloc] init];
        _toolTipDelay = 0.5;
    }
    return self;
}
- (void)dealloc {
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
    NSMutableArray *tips = (NSMutableArray *)[(NSMutableDictionary *)_toolTipsByView objectForKey:view];
    if (!tips) { tips = [NSMutableArray array]; [(NSMutableDictionary *)_toolTipsByView setObject:tips forKey:view]; }
    tip.trackingNum = (long long)[tips count] + 1;
    [tips addObject:tip];
    return tip.trackingNum;
}
- (void)removeToolTipForView:(id)view tag:(long long)tag {
    NSMutableArray *tips = (NSMutableArray *)[(NSMutableDictionary *)_toolTipsByView objectForKey:view];
    for (NSInteger i = (NSInteger)[tips count] - 1; i >= 0; --i)
        if (((NSToolTip *)[tips objectAtIndex:(NSUInteger)i]).trackingNum == tag) [tips removeObjectAtIndex:(NSUInteger)i];
}
- (void)removeAllToolTipsForView:(id)view { [(NSMutableDictionary *)_toolTipsByView removeObjectForKey:view]; }
- (void)displayToolTip:(NSToolTip *)tip { if (tip) { _currentDisplayedNormalToolTip = tip; } }
- (void)abortToolTip { _currentDisplayedNormalToolTip = nil; _currentDisplayedExpansionToolTip = nil; }
- (signed char)isNormalToolTipVisible { return _currentDisplayedNormalToolTip != nil; }
- (signed char)isExpansionToolTipVisible { return _currentDisplayedExpansionToolTip != nil; }
@end
