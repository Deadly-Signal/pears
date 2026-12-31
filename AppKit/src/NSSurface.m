// SPDX-License-Identifier: MIT
#import <AppKit/NSSurface.h>
#import <AppKit/NSScreen.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#include <math.h>
#include <stdatomic.h>

@implementation NSSurface
- (instancetype)initWithFrame:(NSRect)frame inWindow:(NSWindow *)window
{
    self = [super init];
    if (self) {
        _frame = frame;
        _window = window;
        _alphaValue = 1.0;
        _sFlags.needsDisplay = 1;
    }
    return self;
}
- (instancetype)initWithView:(NSView *)view
{
    self = [self initWithFrame:view ? view.frame : NSZeroRect inWindow:view.window];
    if (self) _view = view;
    return self;
}
- (NSView *)view { return _view; }
- (void)setView:(NSView *)view
{
    _view = view;
    if (view) {
        _window = view.window;
        _frame = view.frame;
    }
    [self setNeedsDisplay];
    [self syncSurfaceResolution];
    [self syncBackingStoreResolution];
}
- (NSWindow *)window { return _window; }
- (void)setWindow:(NSWindow *)window {
    if (_window == window) return;
    _window = window;
    [self setNeedsDisplay];
    [self _updateLastScreenNumber];
    [self syncSurfaceResolution];
    [self syncBackingStoreResolution];
}
- (NSRect)frame { return _frame; }
- (void)setFrame:(NSRect)frame { _frame = frame; [self setNeedsDisplay]; }
- (unsigned int)surfaceID { return _surfaceID; }
- (BOOL)isFocused { return atomic_load(&_focused); }
- (BOOL)isOrderedIn { return _sFlags.orderedIn; }
- (BOOL)needsDisplay { return _sFlags.needsDisplay; }
- (BOOL)hasBackingStore { return _backingStore != 0; }
- (NSGraphicsContext *)graphicsContext { return _graphicsContext; }
- (NSScreen *)screen { return _window.screen; }
- (BOOL)isVisible { return _sFlags.orderedIn && _alphaValue > 0.0; }
- (BOOL)isOpaque { return _sFlags.opaque; }
- (void)setOpaque:(BOOL)value { _sFlags.opaque = value != NO; }
- (BOOL)deferSync { return _sFlags.deferSync; }
- (void)setDeferSync:(BOOL)value { _sFlags.deferSync = value != NO; }
- (BOOL)ordersOutWhileAlphaValueIsZero { return _sFlags.ordersOutWhileAlphaValueIsZero; }
- (void)setOrdersOutWhileAlphaValueIsZero:(BOOL)value { _sFlags.ordersOutWhileAlphaValueIsZero = value != NO; }
- (int)saveWeighting { return _saveWeighting; }
- (void)setSaveWeighting:(int)value { _saveWeighting = value; }
- (double)alphaValue { return _alphaValue; }
- (void)setAlphaValue:(double)value
{
    if (!isfinite(value)) return;
    _alphaValue = fmin(1.0, fmax(0.0, value));
    [self updateOrderingForAlphaValue];
}
- (NSRect)_currentSurfaceFrame { return _view ? _view.frame : _frame; }
- (void)setNeedsDisplay { _sFlags.needsDisplay = 1; [_view setNeedsDisplay:YES]; }
- (void)displayIfNeeded
{
    if (_sFlags.needsDisplay) { [_view displayIfNeeded]; _sFlags.needsDisplay = 0; }
}
- (void)clearBackingStore { _backingStore = 0; [self setNeedsDisplay]; }
- (BOOL)lockFocusIfCanDraw {
    if (!_view || !_window) return NO;
    return ((BOOL (*)(id, SEL))objc_msgSend)(_view, sel_registerName("lockFocusIfCanDraw"));
}
- (void)lockFocus { ((void (*)(id, SEL))objc_msgSend)(_view, sel_registerName("lockFocus")); }
- (void)unlockFocus { ((void (*)(id, SEL))objc_msgSend)(_view, sel_registerName("unlockFocus")); }
- (void)flush { ((void (*)(id, SEL))objc_msgSend)(_window, sel_registerName("flushWindow")); }
- (void)flushWithOptions:(NSUInteger)options { (void)options; [self flush]; }
- (void)orderFront { _sFlags.orderedIn = 1; }
- (void)orderBack { _sFlags.orderedIn = 1; }
- (void)orderOut { _sFlags.orderedIn = 0; }
- (void)orderSurface:(NSInteger)surface relativeTo:(id)object { (void)surface; (void)object; }
// TODO: Send the resolution update to WindowServer once a surface has a server-issued ID.
- (void)syncSurfaceResolution
{
    NSScreen *screen = self.screen;
    double resolution = screen ? screen.backingScaleFactor : 1.0;
    if (!isfinite(resolution) || resolution <= 0.0) resolution = 1.0;
    if (_lastResolution == resolution) return;
    _lastResolution = resolution;
}
- (void)syncBackingStoreResolution
{
    // TODO: Resize the server-owned backing store when that service is available.
    [self syncSurfaceResolution];
}
- (void)syncSurfaceWantsExtendedDynamicRange {}
- (void)syncToView:(BOOL)view { (void)view; if (_view) _frame = _view.frame; }
- (void)syncToViewUnconditionally { [self syncToView:YES]; }
- (void)updateColorSpace {}
- (void)updateOrderingForAlphaValue { if (_alphaValue == 0.0 && _sFlags.ordersOutWhileAlphaValueIsZero) [self orderOut]; }
- (void)_disposeSurface { _surfaceID = 0; _sFlags.orderedIn = 0; }
- (void)_disposeBackingStore { _backingStore = 0; }
- (void)_windowDidMove:(id)value {
    (void)value;
    [self syncToViewUnconditionally];
    [self _updateLastScreenNumber];
    [self syncSurfaceResolution];
    [self syncBackingStoreResolution];
}
- (void)_surfaceDidChangeScreen {
    [self _updateLastScreenNumber];
    [self syncSurfaceResolution];
    [self syncBackingStoreResolution];
}
- (void)_updateLastScreenNumber {
    NSNumber *screenNumber = _window ? (NSNumber *)_window.screen.deviceDescription[@"NSScreenNumber"] : nil;
    _lastScreenNumber = screenNumber ? (int)[screenNumber intValue] : 0;
}
- (void)_windowDidChangeScreens:(id)value { (void)value; [self _surfaceDidChangeScreen]; }
- (void)_windowDidChangeWindowNumber:(id)value {
    (void)value;
    [self syncSurfaceResolution];
    [self syncBackingStoreResolution];
}
- (void)_windowDidComeBack:(id)value {
    (void)value;
    [self _createSurface];
    [self _createBackingStore];
    [self syncSurfaceResolution];
    [self syncBackingStoreResolution];
}
- (void)_windowWillClose:(id)value { (void)value; [self _disposeSurface]; }
- (void)_windowWillGoAway:(id)value { (void)value; [self _disposeSurface]; }
- (double)_cgScaleFactor { return _window ? _window.screen.backingScaleFactor : 1.0; }
- (void)_createBackingStore { /* TODO: Allocate a real backing store; don't invent a server handle. */ }
- (void)_createSurface { /* TODO: Obtain a real surface identifier from the window server. */ }
- (void)dealloc { [self _disposeSurface]; [self _disposeBackingStore]; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %p frame=%@>", NSStringFromClass(self.class), self, NSStringFromRect(_frame)]; }
@end
