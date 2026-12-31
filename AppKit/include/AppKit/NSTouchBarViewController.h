// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSViewController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableSet.h>
@class NSTouchBar, NSTouchBarView, NSTouchBarItem;
@interface NSTouchBarViewController : NSViewController {
    NSArray *_touchBars;
    NSMutableSet *_observedBars;
    NSTouchBarView *_touchBarView;
    NSMutableArray *_groupItems;
    NSTouchBarItem *_escapeKeyReplacementItem;
    signed char _needsUpdateTree;
}
@property (copy) NSArray *touchBars;
@property (readonly) NSTouchBarView *touchBarView;
@property (readonly) NSTouchBarItem *escapeKeyReplacementItem;
- (void)forceUpdateTree;
- (void)_updateTree;
- (void)_noteTouchBarsChanged;
- (NSArray *)_expandBars:(NSArray *)bars;
- (void)viewWillLayout;
@end
