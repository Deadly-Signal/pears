// SPDX-License-Identifier: MIT
// Guest smoke fixture for the custom AppKit + test UI shims.
// Exercises framework load, window creation/visibility, drawing and one key path.
// Uses the repository's real AppKit declarations so NSView subclass ivar layout
// matches the framework.
#import <AppKit/NSApplication.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSString.h>
#import <Foundation/NSTimer.h>
#import <CoreGraphics/CoreGraphics.h>
#include <stdio.h>
#include <stdlib.h>

extern const char *PearsAppKitIdentityVersion(void);

@interface SmokeView : NSView {
    BOOL _receivedKey;
}
- (BOOL)receivedKey;
@end

@implementation SmokeView
- (BOOL)receivedKey { return _receivedKey; }
- (BOOL)acceptsFirstResponder { return YES; }
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    fprintf(stderr, "AppKitSmoke: drawRect start\n");
    CGContextRef context = [[NSGraphicsContext currentContext] CGContext];
    if (context == (CGContextRef)0) {
        fprintf(stderr, "AppKitSmoke: drawRect null-context\n");
        return;
    }
    if (_receivedKey)
        CGContextSetRGBFillColor(context, 0.12, 0.32, 0.86, 1.0);
    else
        CGContextSetRGBFillColor(context, 0.12, 0.72, 0.24, 1.0);
    CGContextFillRect(context, self.bounds);
    fprintf(stderr, "AppKitSmoke: drawRect end\n");
}
- (void)keyDown:(NSEvent *)event
{
    _receivedKey = YES;
    fprintf(stderr, "AppKitSmoke: PASS key-code=%u\n", (unsigned)[event keyCode]);
    [self display];
}
@end

@interface SmokeController : NSObject {
    SmokeView *_view;
    NSWindow *_window;
}
- (id)initWithView:(SmokeView *)view window:(NSWindow *)window;
- (void)finish:(NSTimer *)timer;
@end

@implementation SmokeController
- (id)initWithView:(SmokeView *)view window:(NSWindow *)window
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
    if (![_view receivedKey]) {
        fprintf(stderr, "AppKitSmoke: FAIL no key before timeout\n");
        exit(1);
    }
    BOOL before = [_window isVisible];
    [_window close];
    BOOL after = [_window isVisible];
    if (!before || after) {
        fprintf(stderr, "AppKitSmoke: FAIL close visible=%d->%d\n",
            (int)before, (int)after);
        exit(1);
    }
    fprintf(stderr, "AppKitSmoke: PASS window-close visible=1->0\n");
    exit(0);
}
@end

int main(void)
{
    const char *identity = PearsAppKitIdentityVersion();
    if (identity == (const char *)0) {
        fprintf(stderr, "AppKitSmoke: FAIL identity\n");
        return 1;
    }
    fprintf(stderr, "AppKitSmoke: PASS framework-loaded identity=%s\n", identity);
    NSApplication *app = [NSApplication sharedApplication];
    SmokeView *view = [[SmokeView alloc]
        initWithFrame:NSMakeRect(0, 0, 360, 220)];
    NSWindow *window = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(140, 120, 360, 220)
        styleMask:NSWindowStyleMaskTitled
        backing:NSBackingStoreBuffered defer:NO];
    if (window == nil) {
        fprintf(stderr, "AppKitSmoke: FAIL window creation\n");
        return 1;
    }
    [window setTitle:@"pears smoke"];
    [window setContentView:view];
    if (![window makeFirstResponder:view]) {
        fprintf(stderr, "AppKitSmoke: FAIL first responder\n");
        return 1;
    }
    fprintf(stderr, "AppKitSmoke: step makeKeyAndOrderFront\n");
    [window makeKeyAndOrderFront:nil];
    fprintf(stderr, "AppKitSmoke: after makeKeyAndOrderFront visible=%d key=%d responder=%d\n",
        (int)[window isVisible], (int)([app keyWindow] == window),
        (int)([window firstResponder] == view));
    if (![window isVisible] || [app keyWindow] != window ||
        [window firstResponder] != view) {
        fprintf(stderr, "AppKitSmoke: FAIL window state\n");
        return 1;
    }
    fprintf(stderr, "AppKitSmoke: PASS window-shown visible=1\n");
    fflush(stderr);
    SmokeController *controller = [[SmokeController alloc]
        initWithView:view window:window];
    id userInfo = nil;
    [NSTimer scheduledTimerWithTimeInterval:180.0 target:controller
        selector:@selector(finish:) userInfo:userInfo repeats:NO];
    [app finishLaunching];
    [app run];
    return 0;
}
