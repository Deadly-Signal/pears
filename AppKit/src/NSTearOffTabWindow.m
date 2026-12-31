// SPDX-License-Identifier: MIT
#import <AppKit/NSWindow.h>
#import <objc/runtime.h>

@protocol NSTearOffTabWindowDelegate;
@interface NSTearOffTabWindow : NSWindow {
@private
    NSWindow *_tornFromWindow;
    id<NSTearOffTabWindowDelegate> _tabDelegate;
    signed char _didDetachWindow;
    id _eventMonitor;
    NSMutableArray *_deferredEvents;
}
@property (nonatomic) id<NSTearOffTabWindowDelegate> tabDelegate;
- (signed char)didDetachWindow;
- (NSWindow *)detachedWindow;
- (signed char)detachAndMoveWindowToSpaceIfNecessary;
- (void)enteredMissionControlWithTab;
- (void)mouseUpAfterMissionControl;
- (NSWindow *)restoreWindowOnDockDeath;
@end

@implementation NSTearOffTabWindow
@synthesize tabDelegate = _tabDelegate;

- (instancetype)initWithContentRect:(NSRect)rect tornFromWindow:(NSWindow *)window
{
    self = [super initWithContentRect:rect styleMask:NSWindowStyleMaskTitled
                              backing:NSBackingStoreBuffered defer:NO];
    if (self)
        _tornFromWindow = window;
    return self;
}

- (signed char)didDetachWindow
{
    return _didDetachWindow;
}

- (NSWindow *)detachedWindow
{
    return _didDetachWindow ? self : nil;
}

- (signed char)detachAndMoveWindowToSpaceIfNecessary
{
    _didDetachWindow = 1;
    return 1;
}

- (void)enteredMissionControlWithTab
{
}

- (void)mouseUpAfterMissionControl
{
}

- (NSWindow *)restoreWindowOnDockDeath
{
    return _tornFromWindow;
}

- (void)dealloc
{
    _eventMonitor = nil;
    _deferredEvents = nil;
}

@end
