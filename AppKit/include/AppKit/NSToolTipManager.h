// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSToolTip.h>
@class NSMapTable, NSDate, NSTimer, NSWindow, NSToolTipPanel, NSCustomToolTipDrawView;
@interface NSToolTipManager : NSObject {
@private
    NSMapTable *_toolTipsByView;
    double _toolTipDelay;
    NSDate *_timeToolTipRemovedFromScreen;
    void *_toolTipDisplayTimer;
    double _currentFadeValue;
    NSTimer *_fadeTimer;
    NSWindow *_lastToolTipWindow;
    NSToolTip *_currentDisplayedNormalToolTip;
    NSToolTipPanel *_normalToolTipPanel;
    NSCustomToolTipDrawView *_normalToolTipDrawView;
    NSToolTip *_currentDisplayedExpansionToolTip;
    NSToolTipPanel *_expansionToolTipPanel;
    NSCustomToolTipDrawView *_expansionToolTipDrawView;
}
+ (id)sharedToolTipManager;
- (void)setInitialToolTipDelay:(double)delay;
- (long long)setToolTipForView:(id)view rect:(CGRect)rect owner:(id)owner userData:(void *)data;
- (long long)setToolTipForView:(id)view rect:(CGRect)rect displayDelegate:(id)delegate displayInfo:(id)info;
- (void)removeToolTipForView:(id)view tag:(long long)tag;
- (void)removeAllToolTipsForView:(id)view;
- (void)displayToolTip:(NSToolTip *)tip;
- (void)abortToolTip;
- (signed char)isNormalToolTipVisible;
- (signed char)isExpansionToolTipVisible;
@end
