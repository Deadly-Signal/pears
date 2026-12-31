// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSResponder.h>
#import <AppKit/NSAppearance.h>
#import <Foundation/NSGeometry.h>
#include <stdint.h>

@class NSView;
@class NSEvent;
@class NSString;
@class NSColor;
@class NSImage;
@class NSToolbar;
@class NSMutableDictionary;
@class NSWindowAuxiliary;
@class _NSTrackingAreaManager;
@class NSMutableSet;
@class NSScreen;
@class CAContext;
@class CALayer;
@class NSArray;
@class NSKVOForwarder;
@class _NSWMWindowTilingStateController;
@class NSHostedViewScene;
@class NSViewController;
@class NSURL;
typedef unsigned long NSWindowStyleMask;
typedef unsigned long NSBackingStoreType;
enum {
    NSBackingStoreRetained = 0,
    NSBackingStoreNonretained = 1,
    NSBackingStoreBuffered = 2
};
enum {
    NSWindowStyleMaskTitled = 1UL << 0,
    NSWindowStyleMaskClosable = 1UL << 1,
    NSWindowStyleMaskMiniaturizable = 1UL << 2,
    NSWindowStyleMaskResizable = 1UL << 3,
    NSWindowStyleMaskUtilityWindow = 1UL << 4,
    NSWindowStyleMaskDocModalWindow = 1UL << 6,
    NSWindowStyleMaskNonactivatingPanel = 1UL << 7,
    NSWindowStyleMaskTexturedBackground = 1UL << 8,
    NSWindowStyleMaskUnifiedTitleAndToolbar = 1UL << 12,
    NSWindowStyleMaskFullScreen = 1UL << 14,
    NSWindowStyleMaskFullSizeContentView = 1UL << 15
};
typedef unsigned long NSWindowCollectionBehavior;
enum {
    NSWindowCollectionBehaviorDefault = 0,
    NSWindowCollectionBehaviorCanJoinAllSpaces = 1UL << 0,
    NSWindowCollectionBehaviorMoveToActiveSpace = 1UL << 1,
    NSWindowCollectionBehaviorManaged = 1UL << 2,
    NSWindowCollectionBehaviorTransient = 1UL << 3,
    NSWindowCollectionBehaviorStationary = 1UL << 4,
    NSWindowCollectionBehaviorParticipatesInCycle = 1UL << 5,
    NSWindowCollectionBehaviorIgnoresCycle = 1UL << 6,
    NSWindowCollectionBehaviorFullScreenPrimary = 1UL << 7,
    NSWindowCollectionBehaviorFullScreenAuxiliary = 1UL << 8,
    NSWindowCollectionBehaviorFullScreenNone = 1UL << 9
};
typedef long long NSWindowTitleVisibility;
enum {
    NSWindowTitleVisible = 0,
    NSWindowTitleHidden = 1,
    NSWindowTitleHiddenWhenActive = 2,
};

// Partial implementation with Tahoe's measured NSWindow instance layout.
@interface NSWindow : NSResponder <NSAppearanceCustomization> {
@private
    __weak NSResponder *_firstResponder;
    int _level;
    NSColor *_backgroundColor;
    unsigned int _flushDisabled:1;
    unsigned int _ignoreResignEvent:1;
    NSImage *_miniIcon;
    NSSize *_sizeLimits;
    NSString *_frameSaveName;
    NSToolbar *_toolbar;
    id _defaultButtonCell;
    NSView *_initialFirstResponderX;
    NSMutableDictionary *_windowLayoutsByScreenLayout;
    NSMutableDictionary *_lastUserWindowLayoutsByScreenUUID;
    unsigned long long _moveGenerationForScreenLayout;
    unsigned long long _resizeGenerationForScreenLayout;
    unsigned long long _saveWindowLayoutSuspensionCount;
    unsigned int _autoPositionMask;
    signed char _didSetAutoPositionMask;
    NSView *_overlaidSidebar;
    NSView *_overlaidInspector;
    long long _windowNum;
    _NSTrackingAreaManager *_trackingAreaManager;
    NSEvent *_lastWindowMovedEvent;
    NSView *_contentView;
    __weak id _delegate;
    unsigned char _styleMask;
    struct __wFlags {
        unsigned int backing:2; unsigned int visible:1; unsigned int isMainWindow:1;
        unsigned int isKeyWindow:1; unsigned int hidesOnDeactivate:1;
        unsigned int dontFreeWhenClosed:1; unsigned int oneShot:1; unsigned int deferred:1;
        unsigned int unused0:3; unsigned int docEdited:1; unsigned int staticDepthLimit:1;
        unsigned int worksWhenModal:1; unsigned int limitedBecomeKey:1; unsigned int needsFlush:1;
        unsigned int viewsNeedDisplay:1; unsigned int ignoredFirstMouse:1;
        unsigned int repostedFirstMouse:1; unsigned int hasPendingMiniaturize:1;
        unsigned int tempHidden:1; unsigned int floatingPanel:1;
        unsigned int wantsToBeOnMainScreen:1; unsigned int needsBuildLayerTree:1;
        unsigned int deferCanDraw:1; unsigned int titleIsRepresentedFilename:1;
        unsigned int excludedFromWindowsMenu:1; unsigned int depthLimit:4;
        unsigned int delegateReturnsValidRequestor:1; unsigned int lmouseupPending:1;
        unsigned int rmouseupPending:1; unsigned int hasColorSensitiveUI:1;
        unsigned int wantsToRegDragTypes:1; unsigned int needsSyncDeminiaturize:1;
        unsigned int avoidsActivation:1; unsigned int frameSavedUsingTitle:1;
        unsigned int didRegDragTypes:1; unsigned int delayedOneShot:1;
        unsigned int postedNeedsDisplayNote:1; unsigned int unused2:1;
        unsigned int initialFirstResponderTempSet:1; unsigned int autodisplay:1;
        unsigned int tossedFirstEvent:1; unsigned int unused6:1;
        unsigned int autolayoutEngagedSomewhere:1; unsigned int hasRegisteredBackdropViews:1;
        unsigned int unused3:1; unsigned int keyViewSelectionDirection:2;
        unsigned int defaultButtonCellKETemporarilyDisabled:1;
        unsigned int defaultButtonCellKEDisabled:1; unsigned int menuHasBeenSet:1;
        unsigned int unused7:1; unsigned int showingModalFrame:1; unsigned int unused4:1;
        unsigned int makingFirstResponderForMouseDown:1; unsigned int needsZoom:1;
        unsigned int sentWindowNeedsDisplayMsg:1; unsigned int wasModalAtSometime:1;
        unsigned int unused8:1;
    } _wFlags;
    NSWindowAuxiliary *_auxiliaryStorage;
    NSRect _frame;
    NSView *_lastLeftHit;
    NSView *_lastRightHit;
    id _fieldEditor;
    NSView *_borderView;
    NSMutableSet *_dragTypes;
    int _winEventMask;
    unsigned long long _currentZoomState;
    unsigned long long _previousZoomState;
    long long _previousScreenNumber;
    NSRect _previousFrameForScreenChange;
    NSRect _frameAtStartMove;
    NSPoint _cursorLocationAtStartMove;
    NSScreen *_screenAtStartMove;
    signed char _didStartMove;
    signed char _hidesTitlebarWhenShared;
    CAContext *_contentContext;
    CALayer *_contentLayer;
    NSArray *_previewRepresentableActivityItems;
    NSKVOForwarder *_KVOForwarder;
    _NSWMWindowTilingStateController *_tilingStateController;
    long long _orderFrontAnimationType;
    long long _orderOutAnimationType;
    double _effectiveCornerRadius;
    NSHostedViewScene *_hostedViewScene;
    signed char _dontPassResponderSearchBackToApp;
}
+ (NSRect)frameRectForContentRect:(NSRect)rect styleMask:(NSWindowStyleMask)styleMask;
+ (NSRect)contentRectForFrameRect:(NSRect)rect styleMask:(NSWindowStyleMask)styleMask;
- (instancetype)initWithContentRect:(NSRect)rect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)backing
                              defer:(BOOL)defer;
@property (nonatomic, strong) NSView *contentView;
@property (nonatomic, strong) NSViewController *contentViewController;
@property (nonatomic, strong) NSToolbar *toolbar;
@property (nonatomic, weak) id delegate;
@property (nonatomic, strong) NSAppearance *appearance;
@property (nonatomic, readonly, strong) NSAppearance *effectiveAppearance;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *representedFilename;
@property (nonatomic, getter=isDocumentEdited) BOOL documentEdited;
@property NSWindowTitleVisibility titleVisibility;
@property BOOL titlebarAppearsTransparent;
@property (readonly, copy) NSString *frameAutosaveName;
@property (nonatomic, readonly) NSWindowStyleMask styleMask;
@property (nonatomic, readonly, getter=isVisible) BOOL visible;
@property (nonatomic, readonly, getter=isKeyWindow) BOOL keyWindow;
@property (nonatomic, readonly, getter=isMainWindow) BOOL mainWindow;
@property signed char autorecalculatesKeyViewLoop;
@property (nonatomic, readonly) NSRect frame;
@property NSSize minSize;
@property NSSize maxSize;
@property NSSize aspectRatio;
@property NSInteger level;
@property (nonatomic, readonly) NSResponder *firstResponder;
@property (nonatomic, readonly) NSScreen *screen;
@property (nonatomic, readonly) NSScreen *deepestScreen;
@property (nonatomic) NSWindowCollectionBehavior collectionBehavior;
@property (nonatomic, readonly, getter=isZoomed) BOOL zoomed;
- (void)toggleFullScreen:(id)sender;
- (void)setFrameOrigin:(NSPoint)origin;
- (void)setFrameTopLeftPoint:(NSPoint)point;
- (void)center;
- (BOOL)setFrameAutosaveName:(NSString *)name;
- (void)saveFrameUsingName:(NSString *)name;
- (BOOL)setFrameUsingName:(NSString *)name;
- (BOOL)frameFromName:(NSString *)name;
- (NSString *)stringWithSavedFrame;
- (void)setFrameFromString:(NSString *)string;
- (void)setFrame:(NSRect)frame display:(BOOL)display;
- (void)setFrame:(NSRect)frame display:(BOOL)display animate:(BOOL)animate;
- (void)setContentSize:(NSSize)size;
- (NSPoint)convertPointToScreen:(NSPoint)point;
- (NSPoint)convertPointFromScreen:(NSPoint)point;
- (NSRect)convertRectToScreen:(NSRect)rect;
- (NSRect)convertRectFromScreen:(NSRect)rect;
- (BOOL)makeFirstResponder:(NSResponder *)responder;
- (void)selectKeyViewFollowingView:(NSView *)view;
- (void)selectKeyViewPrecedingView:(NSView *)view;
- (void)recalculateKeyViewLoop;
- (void)selectNextKeyView:(id)sender;
- (void)selectPreviousKeyView:(id)sender;
- (void)sendEvent:(NSEvent *)event;
- (BOOL)performKeyEquivalent:(NSEvent *)event;
- (void)display;
- (void)makeKeyAndOrderFront:(id)sender;
- (BOOL)canBecomeKeyWindow;
- (BOOL)canBecomeMainWindow;
- (NSWindow *)parentWindow;
- (BOOL)childWindowCanBecomeKey:(NSWindow *)child;
- (void)makeKeyWindow;
- (void)resignKeyWindow;
- (void)makeMainWindow;
- (void)resignMainWindow;
- (void)performClose:(id)sender;
- (void)miniaturize:(id)sender;
- (void)deminiaturize:(id)sender;
- (void)performMiniaturize:(id)sender;
- (void)zoom:(id)sender;
- (void)performZoom:(id)sender;
@property (nonatomic, readonly, getter=isMiniaturized) BOOL miniaturized;
- (void)endEditingFor:(id)object;
- (id)delegate;
- (void)setDelegate:(id)delegate;
- (void)orderOut:(id)sender;
- (void)orderFront:(id)sender;
- (void)orderBack:(id)sender;
- (void)orderFrontRegardless;
- (void)beginSheet:(NSWindow *)sheet completionHandler:(void (^)(NSInteger returnCode))handler;
- (void)endSheet:(NSWindow *)sheet;
- (void)endSheet:(NSWindow *)sheet returnCode:(NSInteger)returnCode;
@property (nonatomic, readonly) NSWindow *attachedSheet;
@property (nonatomic, readonly) NSWindow *sheetParent;
@property (nonatomic, readonly, getter=isSheet) BOOL sheet;
@property (nonatomic, readonly) NSArray *sheets;
@property (nonatomic, weak) NSView *initialFirstResponder;
- (void)close;
- (void)effectiveAppearanceDidChange;
@end

FOUNDATION_EXPORT NSString * const NSWindowDidChangeEffectiveAppearanceNotification;
