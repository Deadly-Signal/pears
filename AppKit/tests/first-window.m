// SPDX-License-Identifier: MIT
// Guest fixture for the projected first-window slice. Declares only the ABI
// it uses, so it does not depend on the full Foundation/AppKit header tree.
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
typedef void *CGContextRef;
static CGRect MakeRect(double x, double y, double w, double h)
{
    CGRect r = {{x, y}, {w, h}};
    return r;
}
typedef unsigned long NSUInteger;
enum {
    PearsWindowStyleTitled = 1,
    PearsBackingStoreBuffered = 2
};
extern int fprintf(void *, const char *, ...);
extern void *__stderrp;
extern void exit(int);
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
- (void)run;
@end
@interface NSView : NSObject
- (id)initWithFrame:(CGRect)frame;
- (CGRect)bounds;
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
- (id)initWithContentRect:(CGRect)rect styleMask:(NSUInteger)mask
    backing:(NSUInteger)backing defer:(BOOL)defer;
- (void)setTitle:(id)title;
- (void)setContentView:(id)view;
- (BOOL)makeFirstResponder:(id)responder;
- (void)makeKeyAndOrderFront:(id)sender;
- (BOOL)isVisible;
- (void)close;
@end
@interface NSTimer : NSObject
+ (id)scheduledTimerWithTimeInterval:(double)interval target:(id)target
    selector:(SEL)selector userInfo:(id)info repeats:(BOOL)repeats;
@end
@interface NSString : NSObject
+ (id)stringWithUTF8String:(const char *)text;
@end

@interface FirstWindowView : NSView {
    BOOL _receivedKey;
}
- (BOOL)receivedKey;
@end
@implementation FirstWindowView
- (BOOL)receivedKey { return _receivedKey; }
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
    fprintf(__stderrp, "PearsFirstWindow: PASS key-code=%u\n",
        (unsigned)[event keyCode]);
    [self display];
}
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
    if (![_view receivedKey]) {
        fprintf(__stderrp, "PearsFirstWindow: FAIL no key before timeout\n");
        exit(1);
    }
    BOOL before = [_window isVisible];
    [_window close];
    BOOL after = [_window isVisible];
    if (!before || after) {
        fprintf(__stderrp, "PearsFirstWindow: FAIL close visible=%d->%d\n",
            (int)before, (int)after);
        exit(1);
    }
    fprintf(__stderrp, "PearsFirstWindow: PASS window-close visible=1->0\n");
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
        fprintf(__stderrp, "PearsFirstWindow: FAIL identity\n");
        return 1;
    }
    fprintf(__stderrp, "PearsFirstWindow: PASS framework-loaded identity=%s\n", identity);
    id app = [NSApplication sharedApplication];
    FirstWindowView *view = [[FirstWindowView alloc]
        initWithFrame:MakeRect(0, 0, 360, 220)];
    NSWindow *window = [[NSWindow alloc]
        initWithContentRect:MakeRect(140, 120, 360, 220)
        styleMask:PearsWindowStyleTitled
        backing:PearsBackingStoreBuffered defer:NO];
    if (window.frame.origin.x != 140 || window.frame.origin.y != 120 ||
        window.frame.size.width != 360 || window.frame.size.height != 220) {
        fprintf(__stderrp, "PearsFirstWindow: FAIL initial frame\n");
        return 1;
    }
    [window setFrameOrigin:NSMakePoint(160, 140)];
    if (window.frame.origin.x != 160 || window.frame.origin.y != 140) {
        fprintf(__stderrp, "PearsFirstWindow: FAIL frame origin update\n");
        return 1;
    }
    [window setTitle:[NSString stringWithUTF8String:"pears first window"]];
    [window setContentView:view];
    NSView *nestedView = [[NSView alloc] initWithFrame:NSMakeRect(12, 14, 40, 30)];
    [view addSubview:nestedView];
    if (view.window != window || nestedView.window != window) {
        fprintf(__stderrp, "PearsFirstWindow: FAIL view window propagation\n");
        return 1;
    }
    [window makeFirstResponder:view];
    [window makeKeyAndOrderFront:nil];
    if (![window isVisible]) {
        fprintf(__stderrp, "PearsFirstWindow: FAIL window not visible\n");
        return 1;
    }
    fprintf(__stderrp, "PearsFirstWindow: PASS window-shown visible=1\n");
    FirstWindowController *controller = [[FirstWindowController alloc]
        initWithView:view window:window];
    [NSTimer scheduledTimerWithTimeInterval:25.0 target:controller
        selector:@selector(finish:) userInfo:nil repeats:NO];
    [app run];
    return 0;
}
