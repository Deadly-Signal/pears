// SPDX-License-Identifier: MIT
// Guest fixture for the projected first-window slice. Declares only the ABI
// it uses, so it does not depend on the full Foundation/AppKit header tree.
#include <stdio.h>
#include <stdlib.h>
typedef signed char BOOL;
#define YES ((BOOL)1)
#define NO ((BOOL)0)
#define nil ((id)0)
typedef struct objc_object *id;
typedef struct objc_class *Class;
typedef struct objc_selector *SEL;
typedef struct { double x, y; } CGPoint;
typedef struct { double width, height; } CGSize;
typedef struct { CGPoint origin; CGSize size; } CGRect;
typedef CGPoint NSPoint;
typedef CGRect NSRect;
typedef void *CGContextRef;
static CGRect MakeRect(double x, double y, double w, double h)
{
    CGRect r = {{x, y}, {w, h}};
    return r;
}
static CGPoint MakePoint(double x, double y) { return (CGPoint){x, y}; }
#define NSMakeRect MakeRect
#define NSMakePoint MakePoint
typedef unsigned long NSUInteger;
typedef unsigned long NSWindowStyleMask;
enum {
    PearsWindowStyleTitled = 1,
    PearsWindowTitleVisible = 0,
    PearsWindowTitleHidden = 1,
    PearsWindowTitleHiddenWhenActive = 2,
    PearsBackingStoreBuffered = 2
};
extern const char *PearsAppKitIdentityVersion(void);
extern void CGContextSetRGBFillColor(CGContextRef, double, double, double, double);
extern void CGContextFillRect(CGContextRef, CGRect);

__attribute__((objc_root_class))
@interface NSObject {
    Class isa;
}
+ (id)alloc;
- (id)init;
@end
@interface NSApplication : NSObject
+ (id)sharedApplication;
- (id)keyWindow;
- (id)mainWindow;
- (void)finishLaunching;
- (void)run;
- (BOOL)isRunning;
@end
@interface NSView : NSObject
- (id)initWithFrame:(CGRect)frame;
- (CGRect)bounds;
- (id)window;
- (BOOL)acceptsFirstResponder;
- (void)addSubview:(id)view;
- (void)display;
@end
@interface NSEvent : NSObject
- (unsigned short)keyCode;
@end
@interface NSGraphicsContext : NSObject
+ (id)currentContext;
- (CGContextRef)CGContext;
@end
@interface NSWindow : NSObject
+ (CGRect)frameRectForContentRect:(CGRect)rect styleMask:(NSWindowStyleMask)styleMask;
+ (CGRect)contentRectForFrameRect:(CGRect)rect styleMask:(NSWindowStyleMask)styleMask;
- (id)initWithContentRect:(CGRect)rect styleMask:(NSUInteger)mask
    backing:(NSUInteger)backing defer:(BOOL)defer;
@property (readonly) CGRect frame;
@property (readonly) NSWindowStyleMask styleMask;
@property long long titleVisibility;
@property BOOL titlebarAppearsTransparent;
- (id)title;
- (id)screen;
- (id)deepestScreen;
- (void)setTitle:(id)title;
- (id)contentView;
- (void)setContentView:(id)view;
- (void)setFrameOrigin:(CGPoint)origin;
- (CGPoint)convertPointToScreen:(CGPoint)point;
- (CGPoint)convertPointFromScreen:(CGPoint)point;
- (CGRect)convertRectToScreen:(CGRect)rect;
- (CGRect)convertRectFromScreen:(CGRect)rect;
- (id)firstResponder;
- (BOOL)makeFirstResponder:(id)responder;
- (void)makeKeyAndOrderFront:(id)sender;
- (BOOL)isVisible;
- (BOOL)isKeyWindow;
- (BOOL)isMainWindow;
- (void)setDelegate:(id)delegate;
- (void)performClose:(id)sender;
- (void)close;
- (BOOL)setFrameAutosaveName:(id)name;
- (id)frameAutosaveName;
- (void)saveFrameUsingName:(id)name;
- (BOOL)setFrameUsingName:(id)name;
- (id)stringWithSavedFrame;
- (void)setFrameFromString:(id)string;
- (void)setFrame:(CGRect)frame display:(BOOL)display;
@end
@interface NSTimer : NSObject
+ (id)scheduledTimerWithTimeInterval:(double)interval target:(id)target
    selector:(SEL)selector userInfo:(id)info repeats:(BOOL)repeats;
@end
@interface NSString : NSObject
+ (id)stringWithUTF8String:(const char *)text;
- (BOOL)isEqualToString:(id)text;
@end

@interface WindowCloseDelegate : NSObject {
    BOOL _allowClose;
    BOOL _closeDuringRequest;
    unsigned _closeRequests;
}
- (void)setAllowClose:(BOOL)allowClose;
- (void)setCloseDuringRequest:(BOOL)closeDuringRequest;
- (unsigned)closeRequests;
- (void)resetCloseRequests;
- (BOOL)windowShouldClose:(NSWindow *)window;
@end
@implementation WindowCloseDelegate
- (void)setAllowClose:(BOOL)allowClose { _allowClose = allowClose; }
- (void)setCloseDuringRequest:(BOOL)closeDuringRequest
{
    _closeDuringRequest = closeDuringRequest;
}
- (unsigned)closeRequests { return _closeRequests; }
- (void)resetCloseRequests { _closeRequests = 0; }
- (BOOL)windowShouldClose:(NSWindow *)window
{
    (void)window;
    _closeRequests++;
    if (_closeDuringRequest)
        [(id)window close];
    return _allowClose;
}
@end
@interface NSScreen : NSObject
+ (id)mainScreen;
@end

@interface FirstWindowView : NSView {
    BOOL _receivedKey;
    BOOL _throwsOnResign;
    unsigned _willMoveToWindowCount;
    unsigned _didMoveToWindowCount;
}
- (BOOL)receivedKey;
- (void)setThrowsOnResign:(BOOL)enabled;
- (unsigned)willMoveToWindowCount;
- (unsigned)didMoveToWindowCount;
- (BOOL)resignFirstResponder;
- (void)viewWillMoveToWindow:(id)window;
- (void)viewDidMoveToWindow;
@end
@implementation FirstWindowView
- (BOOL)receivedKey { return _receivedKey; }
- (void)setThrowsOnResign:(BOOL)enabled { _throwsOnResign = enabled; }
- (unsigned)willMoveToWindowCount { return _willMoveToWindowCount; }
- (unsigned)didMoveToWindowCount { return _didMoveToWindowCount; }
- (BOOL)resignFirstResponder
{
    if (_throwsOnResign) {
        _throwsOnResign = NO;
        @throw self;
    }
    return YES;
}
- (void)viewWillMoveToWindow:(id)window
{
    (void)window;
    _willMoveToWindowCount++;
}
- (void)viewDidMoveToWindow { _didMoveToWindowCount++; }
- (BOOL)acceptsFirstResponder { return YES; }
- (void)drawRect:(CGRect)dirtyRect
{
    (void)dirtyRect;
    CGContextRef context = [[NSGraphicsContext currentContext] CGContext];
    if (context == (CGContextRef)0)
        return;
    if (_receivedKey)
        CGContextSetRGBFillColor(context, 0.12, 0.32, 0.86, 1.0);
    else
        CGContextSetRGBFillColor(context, 0.12, 0.72, 0.24, 1.0);
    CGContextFillRect(context, [self bounds]);
}
- (void)keyDown:(NSEvent *)event
{
    _receivedKey = YES;
    fprintf(stderr, "PearsFirstWindow: PASS key-code=%u\n",
        (unsigned)[event keyCode]);
    [self display];
}
@end

@interface RejectingFirstResponder : NSObject
- (BOOL)acceptsFirstResponder;
@end
@implementation RejectingFirstResponder
- (BOOL)acceptsFirstResponder { return NO; }
@end

@interface AcceptingResponderView : NSView
@end
@implementation AcceptingResponderView
- (BOOL)acceptsFirstResponder { return YES; }
@end

@interface FirstWindowController : NSObject {
    FirstWindowView *_view;
    NSWindow *_window;
}
- (id)initWithView:(FirstWindowView *)view window:(NSWindow *)window;
- (void)finish:(NSTimer *)timer;
@end
@implementation FirstWindowController
- (id)initWithView:(FirstWindowView *)view window:(NSWindow *)window
{
    if ((self = [super init]) != nil) {
        _view = view;
        _window = window;
    }
    return self;
}
- (void)finish:(NSTimer *)timer
{
    (void)timer;
    NSApplication *application = [NSApplication sharedApplication];
    if (![application isRunning]) {
        fprintf(stderr, "PearsFirstWindow: FAIL application loop state\n");
        exit(1);
    }
    if (![_view receivedKey]) {
        fprintf(stderr, "PearsFirstWindow: FAIL no key before timeout\n");
        exit(1);
    }
    BOOL before = [_window isVisible];
    [_window close];
    BOOL after = [_window isVisible];
    if (!before || after || application.keyWindow != nil ||
        application.mainWindow != nil) {
        fprintf(stderr, "PearsFirstWindow: FAIL close visible=%d->%d\n",
            (int)before, (int)after);
        exit(1);
    }
    fprintf(stderr, "PearsFirstWindow: PASS window-close visible=1->0\n");
    exit(0);
}
@end

int main(void)
{
    const char *identity = PearsAppKitIdentityVersion();
    int valid = identity != (const char *)0;
    const char *p = identity;
    const char *expected = "pears-appkit-overlay-1";
    int i = 0;
    while (valid && (p[i] != '\0' || expected[i] != '\0')) {
        if (p[i] != expected[i]) valid = 0;
        i++;
    }
    if (!valid) {
        fprintf(stderr, "PearsFirstWindow: FAIL identity\n");
        return 1;
    }
    fprintf(stderr, "PearsFirstWindow: PASS framework-loaded identity=%s\n", identity);
    id app = [NSApplication sharedApplication];
    FirstWindowView *view = [[FirstWindowView alloc]
        initWithFrame:MakeRect(0, 0, 360, 220)];
    NSWindow *window = [[NSWindow alloc]
        initWithContentRect:MakeRect(140, 120, 360, 220)
        styleMask:PearsWindowStyleTitled
        backing:PearsBackingStoreBuffered defer:NO];
    if (window.frame.origin.x != 140 || window.frame.origin.y != 120 ||
        window.frame.size.width != 360 || window.frame.size.height != 220 ||
        window.styleMask != PearsWindowStyleTitled ||
        window.titleVisibility != PearsWindowTitleVisible ||
        window.titlebarAppearsTransparent) {
        fprintf(stderr, "PearsFirstWindow: FAIL initial frame\n");
        return 1;
    }
    window.titleVisibility = PearsWindowTitleHiddenWhenActive;
    window.titlebarAppearsTransparent = YES;
    if (window.titleVisibility != PearsWindowTitleHiddenWhenActive ||
        !window.titlebarAppearsTransparent) {
        fprintf(stderr, "PearsFirstWindow: FAIL titlebar property roundtrip\n");
        return 1;
    }
    window.titleVisibility = PearsWindowTitleHidden;
    window.titlebarAppearsTransparent = NO;
    if (window.titleVisibility != PearsWindowTitleHidden ||
        window.titlebarAppearsTransparent) {
        fprintf(stderr, "PearsFirstWindow: FAIL titlebar property reset\n");
        return 1;
    }
    window.titleVisibility = PearsWindowTitleVisible;
    window.title = @"Initial chrome title";
    window.title = @"Updated chrome title";
    if (![window.title isEqualToString:@"Updated chrome title"]) {
        fprintf(stderr, "PearsFirstWindow: FAIL title update\n");
        return 1;
    }
    CGRect contentRect = MakeRect(3, 4, 200, 100);
    CGRect frameRect = [NSWindow frameRectForContentRect:contentRect
        styleMask:PearsWindowStyleTitled];
    CGRect restoredRect = [NSWindow contentRectForFrameRect:frameRect
        styleMask:PearsWindowStyleTitled];
    if (frameRect.origin.x != contentRect.origin.x ||
        frameRect.origin.y != contentRect.origin.y ||
        frameRect.size.width != contentRect.size.width ||
        frameRect.size.height != contentRect.size.height ||
        restoredRect.origin.x != contentRect.origin.x ||
        restoredRect.origin.y != contentRect.origin.y ||
        restoredRect.size.width != contentRect.size.width ||
        restoredRect.size.height != contentRect.size.height) {
        fprintf(stderr, "PearsFirstWindow: FAIL undecorated frame conversion\n");
        return 1;
    }
    [window setFrameOrigin:NSMakePoint(160, 140)];
    if (window.frame.origin.x != 160 || window.frame.origin.y != 140) {
        fprintf(stderr, "PearsFirstWindow: FAIL frame origin update\n");
        return 1;
    }
    id autosaveName = [NSString stringWithUTF8String:"PearsFirstWindowFixture"];
    if (![window setFrameAutosaveName:autosaveName] ||
        ![[window frameAutosaveName] isEqualToString:autosaveName]) {
        fprintf(stderr, "PearsFirstWindow: FAIL frame autosave registration\n");
        return 1;
    }
    [window setFrameOrigin:NSMakePoint(170, 150)];
    CGRect savedFrame = window.frame;
    [window setFrameOrigin:NSMakePoint(190, 170)];
    if (![window setFrameUsingName:autosaveName] ||
        window.frame.origin.x != savedFrame.origin.x ||
        window.frame.origin.y != savedFrame.origin.y) {
        fprintf(stderr, "PearsFirstWindow: FAIL frame autosave restore\n");
        return 1;
    }
    [window saveFrameUsingName:autosaveName];
    if (![window setFrameAutosaveName:nil] || [window frameAutosaveName] != nil) {
        fprintf(stderr, "PearsFirstWindow: FAIL frame autosave disable\n");
        return 1;
    }
    NSPoint screenPoint = [window convertPointToScreen:NSMakePoint(3, 4)];
    NSPoint windowPoint = [window convertPointFromScreen:screenPoint];
    NSRect screenRect = [window convertRectToScreen:NSMakeRect(5, 6, 7, 8)];
    NSRect windowRect = [window convertRectFromScreen:screenRect];
    if (screenPoint.x != 163 || screenPoint.y != 144 ||
        windowPoint.x != 3 || windowPoint.y != 4 ||
        screenRect.origin.x != 165 || screenRect.origin.y != 146 ||
        windowRect.origin.x != 5 || windowRect.origin.y != 6) {
        fprintf(stderr, "PearsFirstWindow: FAIL window screen conversion\n");
        return 1;
    }
    id title = [NSString stringWithUTF8String:"pears first window"];
    [window setTitle:title];
    if (![[window title] isEqualToString:title] || [window screen] == nil ||
        [window screen] != [window deepestScreen]) {
        fprintf(stderr, "PearsFirstWindow: FAIL title or screen mapping\n");
        return 1;
    }
    [window setContentView:view];
    NSView *nestedView = [[NSView alloc] initWithFrame:MakeRect(12, 14, 40, 30)];
    [view addSubview:nestedView];
    if (view.window != window || nestedView.window != window ||
        [view willMoveToWindowCount] != 1 || [view didMoveToWindowCount] != 1) {
        fprintf(stderr, "PearsFirstWindow: FAIL view window propagation\n");
        return 1;
    }
    RejectingFirstResponder *rejectingResponder =
        [[RejectingFirstResponder alloc] init];
    NSView *detachedResponder = [[NSView alloc]
        initWithFrame:MakeRect(0, 0, 20, 20)];
    if (![window makeFirstResponder:view] ||
        [window makeFirstResponder:rejectingResponder] ||
        [window firstResponder] != view ||
        [window makeFirstResponder:detachedResponder] ||
        [window firstResponder] != view) {
        fprintf(stderr, "PearsFirstWindow: FAIL responder eligibility validation\n");
        return 1;
    }
    AcceptingResponderView *nestedResponder = [[AcceptingResponderView alloc]
        initWithFrame:MakeRect(0, 0, 10, 10)];
    [view addSubview:nestedResponder];
    [view setThrowsOnResign:YES];
    BOOL caughtResponderException = NO;
    @try {
        (void)[window makeFirstResponder:nestedResponder];
    } @catch (id exception) {
        (void)exception;
        caughtResponderException = YES;
    }
    if (!caughtResponderException || [window firstResponder] != view ||
        ![window makeFirstResponder:nestedResponder] ||
        [window firstResponder] != nestedResponder) {
        fprintf(stderr, "PearsFirstWindow: FAIL responder transition recovery\n");
        return 1;
    }
    (void)[window makeFirstResponder:view];
    NSWindow *transferWindow = [[NSWindow alloc]
        initWithContentRect:MakeRect(500, 120, 240, 160)
                  styleMask:0 backing:PearsBackingStoreBuffered defer:NO];
    if (transferWindow == nil) {
        fprintf(stderr, "PearsFirstWindow: FAIL second window creation\n");
        return 1;
    }
    [transferWindow setContentView:view];
    if (window.contentView != nil || view.window != transferWindow ||
        nestedView.window != transferWindow || [view willMoveToWindowCount] != 3 ||
        [view didMoveToWindowCount] != 3) {
        fprintf(stderr, "PearsFirstWindow: FAIL view transfer between windows\n");
        return 1;
    }
    [window setContentView:view];
    if (transferWindow.contentView != nil || view.window != window ||
        nestedView.window != window || [view willMoveToWindowCount] != 5 ||
        [view didMoveToWindowCount] != 5) {
        fprintf(stderr, "PearsFirstWindow: FAIL view transfer back to window\n");
        return 1;
    }
    FirstWindowView *replacementView = [[FirstWindowView alloc]
        initWithFrame:MakeRect(0, 0, 120, 80)];
    NSView *replacementChild = [[NSView alloc] initWithFrame:MakeRect(8, 9, 20, 18)];
    [replacementView addSubview:replacementChild];
    if (![window makeFirstResponder:view]) {
        fprintf(stderr, "PearsFirstWindow: FAIL select content responder\n");
        return 1;
    }
    [window setContentView:replacementView];
    if (view.window != nil || nestedView.window != nil ||
        replacementView.window != window || replacementChild.window != window ||
        [window firstResponder] != window || [view willMoveToWindowCount] != 6 ||
        [view didMoveToWindowCount] != 6 ||
        [replacementView willMoveToWindowCount] != 1 ||
        [replacementView didMoveToWindowCount] != 1) {
        fprintf(stderr, "PearsFirstWindow: FAIL content-view replacement ownership\n");
        return 1;
    }
    [window setContentView:view];
    if (replacementView.window != nil || replacementChild.window != nil ||
        view.window != window || nestedView.window != window ||
        [replacementView willMoveToWindowCount] != 2 ||
        [replacementView didMoveToWindowCount] != 2 ||
        [view willMoveToWindowCount] != 7 || [view didMoveToWindowCount] != 7) {
        fprintf(stderr, "PearsFirstWindow: FAIL content-view replacement restore\n");
        return 1;
    }
    [transferWindow makeKeyAndOrderFront:nil];
    if (![transferWindow isVisible] || ![transferWindow isKeyWindow] ||
        ![transferWindow isMainWindow] || [window isKeyWindow] ||
        [app keyWindow] != transferWindow || [app mainWindow] != transferWindow) {
        fprintf(stderr, "PearsFirstWindow: FAIL key/main transition to second window\n");
        return 1;
    }
    [window makeKeyAndOrderFront:nil];
    if (![window isKeyWindow] || ![window isMainWindow] ||
        [transferWindow isKeyWindow] || [transferWindow isMainWindow] ||
        [app keyWindow] != window || [app mainWindow] != window) {
        fprintf(stderr, "PearsFirstWindow: FAIL key/main transition back to first window\n");
        return 1;
    }
    WindowCloseDelegate *closeDelegate = [[WindowCloseDelegate alloc] init];
    [transferWindow setDelegate:closeDelegate];
    [transferWindow makeKeyAndOrderFront:nil];
    [transferWindow performClose:nil];
    if (![transferWindow isVisible] || ![transferWindow isKeyWindow] ||
        [closeDelegate closeRequests] != 1 ||
        [app keyWindow] != transferWindow) {
        fprintf(stderr, "PearsFirstWindow: FAIL close veto preserves key window\n");
        return 1;
    }
    [closeDelegate setAllowClose:YES];
    [closeDelegate resetCloseRequests];
    [transferWindow performClose:nil];
    if ([transferWindow isVisible] || [transferWindow isKeyWindow] ||
        [closeDelegate closeRequests] != 2 ||
        [app keyWindow] != nil || [app mainWindow] != nil) {
        fprintf(stderr, "PearsFirstWindow: FAIL accepted close clears window state\n");
        return 1;
    }
    WindowCloseDelegate *reentrantCloseDelegate = [[WindowCloseDelegate alloc] init];
    [reentrantCloseDelegate setAllowClose:YES];
    [reentrantCloseDelegate setCloseDuringRequest:YES];
    NSWindow *reentrantCloseWindow = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(120, 130, 180, 100)
                  styleMask:0 backing:PearsBackingStoreBuffered defer:NO];
    [reentrantCloseWindow setDelegate:reentrantCloseDelegate];
    [reentrantCloseWindow makeKeyAndOrderFront:nil];
    [reentrantCloseWindow performClose:nil];
    if ([reentrantCloseWindow isVisible] ||
        [reentrantCloseDelegate closeRequests] != 1) {
        fprintf(stderr, "PearsFirstWindow: FAIL reentrant close is requested once\n");
        return 1;
    }
    fprintf(stderr, "PearsFirstWindow: PASS key-main transitions and close delegate\n");
    [window makeFirstResponder:view];
    [window makeKeyAndOrderFront:nil];
    if (![window isVisible]) {
        fprintf(stderr, "PearsFirstWindow: FAIL window not visible\n");
        return 1;
    }
    fprintf(stderr, "PearsFirstWindow: PASS window-shown visible=1\n");
    FirstWindowController *controller = [[FirstWindowController alloc]
        initWithView:view window:window];
    [app finishLaunching];
    [NSTimer scheduledTimerWithTimeInterval:25.0 target:controller
        selector:@selector(finish:) userInfo:nil repeats:NO];
    [app run];
    return 0;
}
