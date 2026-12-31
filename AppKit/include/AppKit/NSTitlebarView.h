// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSTrackingArea;
@class NSThemeFrame;
@class NSMutableArray;

@interface NSTitlebarView : NSView {
@private
    signed char _transparent;
    NSTrackingArea *_buttonGroupTrackingArea;
    NSThemeFrame *_associatedThemeFrame;
    NSMutableArray *_sectionBackgroundViews;
    NSMutableArray *_sectionBackgroundViewGroupNames;
    NSView *_captureBackdropHostingView;
    signed char _hasSidebar;
    signed char _hasTrailingSidebar;
    NSInteger _blendingMode;
    NSString *_titleGroupName;
}
@property(nonatomic, getter=isTransparent) BOOL transparent;
@property(nonatomic, weak) NSThemeFrame *associatedThemeFrame;
@property(nonatomic) BOOL hasSidebar;
@property(nonatomic) BOOL hasTrailingSidebar;
@property(nonatomic) NSInteger blendingMode;
@property(nonatomic, copy) NSString *titleGroupName;
- (void)layout;
- (void)setFrameSize:(NSSize)size;
@end
