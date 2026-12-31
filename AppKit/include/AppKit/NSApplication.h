// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSResponder.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>

@class NSApplication;
@class NSDate;
@class NSString;
@class NSAppearance;
@class NSColor;
@class NSDockTile;
@class NSHashTable;
@class NSMenu;
@class NSOpenPanel;
@class NSPointerArray;
@class NSWindow;
@class NSMutableArray;
typedef struct _NSModalSession *NSModalSession;
enum {
    NSRunStoppedResponse = -1000,
    NSRunAbortedResponse = -1001,
    NSRunContinuesResponse = -1002
};
typedef NS_ENUM(NSInteger, NSApplicationActivationPolicy) {
    NSApplicationActivationPolicyRegular = 0,
    NSApplicationActivationPolicyAccessory = 1,
    NSApplicationActivationPolicyProhibited = 2
};
typedef unsigned long long NSApplicationPresentationOptions;
extern NSString *const NSApplicationWillTerminateNotification;
extern NSString *const NSApplicationDidTerminateNotification;
typedef NS_OPTIONS(NSUInteger, NSApplicationOcclusionState) {
    NSApplicationOcclusionStateVisible = 1UL << 0
};
enum {
    NSApplicationPresentationDefault = 0,
    NSApplicationPresentationAutoHideDock = 1ULL << 0,
    NSApplicationPresentationHideDock = 1ULL << 1,
    NSApplicationPresentationAutoHideMenuBar = 1ULL << 2,
    NSApplicationPresentationHideMenuBar = 1ULL << 3,
    NSApplicationPresentationDisableAppleMenu = 1ULL << 4,
    NSApplicationPresentationDisableProcessSwitching = 1ULL << 5,
    NSApplicationPresentationDisableForceQuit = 1ULL << 6,
    NSApplicationPresentationDisableSessionTermination = 1ULL << 7,
    NSApplicationPresentationDisableHideApplication = 1ULL << 8,
    NSApplicationPresentationDisableMenuBarTransparency = 1ULL << 9
};
@protocol NSApplicationEventDelegate;
extern NSApplication *NSApp;

// Application state uses Tahoe's pinned ivars; integration state is associated.
@interface NSApplication : NSResponder {
    // Tahoe 26 instance layout. Event queue and wake state live in associations.
    NSWindow *_keyWindow;
    NSWindow *_mainWindow;
    id _delegate;
    NSEvent *_currentEvent;
    NSPointerArray *_windowList;
    NSPointerArray *_hiddenList;
    struct __NSAppleEventManagerSuspension *_appleEventSuspensionID;
    NSHashTable *_openWindows;
    NSWindow *_previousKeyWindowX;
    id <NSApplicationEventDelegate> _eventDelegate;
    NSAppearance *_appearance;
    struct __CFRunLoopObserver *_windowUpdateObserver;
    NSDockTile *_dockTile;
    unsigned long long _publicGestureMask;
    unsigned long long _actualGestureMask;
    struct OpaqueEventHandlerRef *_gestureHandler;
    long long _gestureWindowNumber;
    long long _magnifyWindowNumber;
    long long _rotateWindowNumber;
    long long _squeezeWindowNumber;
    long long _touchesWindowNumber;
    long long _spaceChangedNotificationCount;
    NSMenu *_menuForFullScreenItem;
    NSMenu *_menuForFeedbackItem;
    long long _fullscreenTransitionCount;
    id _eventBlockingLocalMonitor;
    NSMutableArray *_delayedEventBlockingTransitionEvents;
    id _eventBailOutForAppLaunch;
    NSOpenPanel *_appCentricOpenPanel;
    unsigned int _suppressGestureSubMaskChanges : 1;
    unsigned int _insertedCharPaletteMenuItem : 1;
    unsigned int _didReceiveSCM : 1;
    void (^_terminateReplyHandler)(void);
    short _running;
    struct __appFlags {
        unsigned int _hidden : 1;
        unsigned int _appleEventActivationInProgress : 1;
        unsigned int _active : 1;
        unsigned int _hasBeenRun : 1;
        unsigned int _doingUnhide : 1;
        unsigned int _delegateReturnsValidRequestor : 1;
        unsigned int _deactPending : 1;
        unsigned int _invalidState : 1;
        unsigned int _invalidEvent : 1;
        unsigned int _postedWindowsNeedUpdateNote : 1;
        unsigned int _isSiriActive : 1;
        unsigned int _doingHide : 1;
        unsigned int _dontSendShouldTerminate : 1;
        unsigned int _ignoresFullScreen : 1;
        unsigned int _finishedLaunching : 1;
        unsigned int _hasEventDelegate : 1;
        unsigned int _inTerminate : 1;
        unsigned int _inTerminatePastPointOfNoReturn : 1;
        unsigned int _didNSOpenOrPrint : 1;
        unsigned int _inDealloc : 1;
        unsigned int _pendingDidFinish : 1;
        unsigned int _hasKeyFocus : 1;
        unsigned int _panelsNonactivating : 1;
        unsigned int _hiddenOnLaunch : 1;
        unsigned int _openStatus : 2;
        unsigned int _batchOrdering : 1;
        unsigned int _waitingForTerminationReply : 1;
        unsigned int _isSpotlightActive : 1;
        unsigned int _enumeratingMemoryPressureHandlers : 1;
        unsigned int _didTryRestoringPersistentState : 1;
        unsigned int _windowDragging : 1;
        unsigned int _mightBeSwitching : 1;
    } _appFlags;
    id _mainMenu;
    NSColor *_accentColor;
    long long _accentColorGeneration;
    id <NSObject> _gracefulTerminationActivity;
    signed char _inFullScreen;
    signed char _autoHideToolbar;
    signed char _disableCursorLocationAssistance;
    signed char _shieldsDisplaySafeAreas;
}
+ (NSApplication *)sharedApplication;
@property (nonatomic, readonly) NSWindow *keyWindow;
@property (nonatomic, readonly) NSWindow *mainWindow;
@property (nonatomic, readonly) NSEvent *currentEvent;
@property (nonatomic, assign) id delegate;
@property (nonatomic, readonly) NSWindow *modalWindow;
@property (nonatomic, readonly, copy) NSArray *orderedWindows;
@property (nonatomic, readonly, getter=isActive) BOOL active;
@property (nonatomic, readonly, getter=isHidden) BOOL hidden;
@property (nonatomic, readonly) NSApplicationOcclusionState occlusionState;
@property (nonatomic, strong) NSMenu *mainMenu;
@property (nonatomic, strong) NSMenu *windowsMenu;
@property (nonatomic, strong) NSMenu *dockMenu;
@property (nonatomic, strong) NSMenu *servicesMenu;
@property (nonatomic, assign) id servicesProvider;
- (void)showHelp:(id)sender;
- (id)validRequestorForSendType:(NSString *)sendType returnType:(NSString *)returnType;
- (void)registerServicesMenuSendTypes:(NSArray *)sendTypes returnTypes:(NSArray *)returnTypes;
- (void)terminate:(id)sender;
- (void)replyToApplicationShouldTerminate:(BOOL)shouldTerminate;
- (NSApplicationActivationPolicy)activationPolicy;
- (BOOL)setActivationPolicy:(NSApplicationActivationPolicy)policy;
@property (nonatomic) NSApplicationPresentationOptions presentationOptions;
- (void)activate;
- (void)activateIgnoringOtherApps:(BOOL)ignoreOtherApps;
- (void)deactivate;
- (void)hide:(id)sender;
- (void)unhide:(id)sender;
- (NSArray *)makeWindowsPerform:(SEL)selector inOrder:(BOOL)order;
- (id)targetForAction:(SEL)action;
- (id)targetForAction:(SEL)action to:(id)target from:(id)sender;
- (BOOL)sendAction:(SEL)action to:(id)target from:(id)sender;
- (void)finishLaunching;
- (void)run;
- (NSEvent *)nextEventMatchingMask:(NSEventMask)mask untilDate:(NSDate *)expiration
                            inMode:(NSString *)mode dequeue:(BOOL)dequeue;
- (void)postEvent:(NSEvent *)event atStart:(BOOL)atStart;
- (void)sendEvent:(NSEvent *)event;
- (NSInteger)runModalForWindow:(NSWindow *)window;
- (NSModalSession)beginModalSessionForWindow:(NSWindow *)window;
- (NSInteger)runModalSession:(NSModalSession)session;
- (void)endModalSession:(NSModalSession)session;
- (void)stopModal;
- (void)stopModalWithCode:(NSInteger)returnCode;
- (void)abortModal;
- (BOOL)isRunning;
- (void)stop:(id)sender;
- (void)orderFrontCharacterPalette:(id)sender;
- (BOOL)validateMenuItem:(id)item;
- (BOOL)validateUserInterfaceItem:(id)item;
- (void)hideOtherApplications:(id)sender;
- (NSMenu *)applicationDockMenu:(NSApplication *)sender;
- (void)updateWindowsItem;
@end
