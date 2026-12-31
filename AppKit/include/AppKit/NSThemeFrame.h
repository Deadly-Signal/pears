// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSTitledFrame.h>

@class NSButton;
@class NSTrackingArea;
@class NSTitlebarView;
@class NSTitlebarContainerView;
@class NSMapTable;
@interface NSThemeFrame : NSTitledFrame {
@private
    NSButton *toolbarButton;
    int _toolbarVisibleStatus;
    NSView *_temporaryContentView;
    NSSize _showToolbarPreWindowSize;
    NSButton *fullScreenButton;
    NSTrackingArea *_leftGroupTrackingArea;
    NSTrackingArea *_rightGroupTrackingArea;
    struct { unsigned int mouseInsideLeftGroup:1; unsigned int disableMouseInsideLeftGroup:1;
        unsigned int mouseInsideRightGroup:1; unsigned int movableByBottomBar:1;
        unsigned int removingToolbarForEnteringFullScreen:1; unsigned int suppressTitleBackgroundDrawing:1;
        unsigned int suppressTitleDrawing:1; unsigned int suppressBackgroundCellDrawing:1;
        unsigned int hasCachedWindowCornerRadius:1; unsigned int autoFlattenEnabled:1;
        unsigned int addingKnownSubview:1; unsigned int hasUnknownSubview:1;
        unsigned int titlebarViewInFullScreen:1; unsigned int useViewsHeight:1;
        unsigned int useViewsMinHeight:1; unsigned int pendingWillChangeCount:8;
        unsigned int needsSidebarPositionUpdate:1; unsigned int needsAuxiliaryViewPositionUpdate:1;
        unsigned int prefersFullWidthTitlebarWhenAccessoriesVisible:1; } _tFlags;
    int widgetState;
    NSString *_displayName;
    NSButton *lockButton;
    double topBorderThickness;
    double bottomBorderThickness;
    id _sidebarTrackingAdapter;
    id _trailingSidebarTrackingAdapter;
    id _windowFullScreenObservers[2];
    NSView *_windowBackdropCaptureView;
    NSSize _stoplightOffset;
    double _sidebarDividerPosition;
    double _trailingSidebarDividerPosition;
    double _sidebarLogicalDividerPosition;
    double _trailingSidebarLogicalDividerPosition;
    NSTitlebarView *_titlebarView;
    NSTitlebarContainerView *_titlebarContainerView;
    id _sheetDimmingView;
    NSMapTable *_associatedViewsToUnderTitlebarViews;
    double _cachedCornerRadius;
    void *_cachedCornerPath;
}
- (NSTitlebarView *)titlebarView;
- (NSRect)titlebarRect;
- (void)tile;
@end
