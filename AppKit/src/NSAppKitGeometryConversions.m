// SPDX-License-Identifier: MIT
#import <AppKit/NSAppKitGeometryConversions.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSScreen.h>
#import <AppKit/NSApplication.h>

static NSWindow *PearsContextWindow(void)
{
    NSApplication *application = [NSApplication sharedApplication];
    return application.keyWindow ?: application.mainWindow;
}

@implementation NSAppKitGeometryConversions
+ (instancetype)defaultConversions { static NSAppKitGeometryConversions *value; if (!value) value = [[self alloc] init]; return value; }
- (NSPoint)convertPoint:(NSPoint)p fromView:(NSView *)v toView:(NSView *)d { return [v convertPoint:p toView:d]; }
- (NSPoint)convertPoint:(NSPoint)p fromView:(NSView *)v toWindow:(NSWindow *)w {
    NSWindow *sourceWindow = v.window;
    if (!sourceWindow || !w) return p;
    return [w convertPointFromScreen:[sourceWindow convertPointToScreen:[v convertPoint:p toView:nil]]];
}
- (NSPoint)convertPoint:(NSPoint)p fromWindow:(NSWindow *)w toView:(NSView *)v {
    NSWindow *destinationWindow = v.window;
    if (!w || !v || !destinationWindow) return p;
    NSPoint screenPoint = [w convertPointToScreen:p];
    NSPoint targetWindowPoint = [destinationWindow convertPointFromScreen:screenPoint];
    return [v convertPoint:targetWindowPoint fromView:nil];
}
- (NSPoint)convertPoint:(NSPoint)p fromWindow:(NSWindow *)s toWindow:(NSWindow *)d {
    if (!s || !d) return p;
    return [d convertPointFromScreen:[s convertPointToScreen:p]];
}
- (NSPoint)convertPoint:(NSPoint)p fromWindowToScreen:(NSScreen *)s {
    (void)s;
    NSWindow *window = PearsContextWindow();
    if (window == nil)
        return p;
    return [window convertPointToScreen:p];
}
- (NSPoint)convertPoint:(NSPoint)p fromViewToScreen:(NSScreen *)s {
    (void)s;
    // Tahoe's private selector has no source-view argument. Its implementation
    // uses the main window's content view as the source coordinate space.
    NSWindow *window = [NSApplication sharedApplication].mainWindow;
    if (window == nil)
        return p;
    return [window convertPointToScreen:[window.contentView convertPoint:p toView:nil]];
}
- (NSPoint)convertPoint:(NSPoint)p fromScreenToWindow:(NSWindow *)w { return [w convertPointFromScreen:p]; }
- (NSPoint)convertPoint:(NSPoint)p fromScreenToView:(NSView *)v {
    NSWindow *window = v.window;
    if (!v || !window) return p;
    return [v convertPoint:[window convertPointFromScreen:p] fromView:nil];
}
- (NSRect)convertRect:(NSRect)r fromView:(NSView *)v toView:(NSView *)d { return [v convertRect:r toView:d]; }
- (NSRect)convertRect:(NSRect)r fromView:(NSView *)v toWindow:(NSWindow *)w {
    NSWindow *sourceWindow = v.window;
    if (!sourceWindow || !w) return r;
    NSRect windowRect = [v convertRect:r toView:nil];
    NSRect screenRect = [sourceWindow convertRectToScreen:windowRect];
    return [w convertRectFromScreen:screenRect];
}
- (NSRect)convertRect:(NSRect)r fromWindow:(NSWindow *)w toView:(NSView *)v {
    NSWindow *destinationWindow = v.window;
    if (!w || !v || !destinationWindow) return r;
    NSRect screenRect = [w convertRectToScreen:r];
    NSRect targetWindowRect = [destinationWindow convertRectFromScreen:screenRect];
    return [v convertRect:targetWindowRect fromView:nil];
}
- (NSRect)convertRect:(NSRect)r fromWindow:(NSWindow *)s toWindow:(NSWindow *)d {
    if (!s || !d) return r;
    return [d convertRectFromScreen:[s convertRectToScreen:r]];
}
- (NSRect)convertRect:(NSRect)r fromWindowToScreen:(NSScreen *)s {
    (void)s;
    NSWindow *window = PearsContextWindow();
    if (window == nil)
        return r;
    return [window convertRectToScreen:r];
}
- (NSRect)convertRect:(NSRect)r fromScreenToWindow:(NSWindow *)w { return [w convertRectFromScreen:r]; }
- (NSRect)convertRect:(NSRect)r fromViewToScreen:(NSScreen *)s {
    (void)s;
    // Match the point overload: Tahoe uses the main window's content view as
    // the source coordinate space because this selector omits the source view.
    NSWindow *window = [NSApplication sharedApplication].mainWindow;
    if (window == nil)
        return r;
    return [window convertRectToScreen:[window.contentView convertRect:r toView:nil]];
}
- (NSRect)convertRect:(NSRect)r fromScreenToView:(NSView *)v {
    NSWindow *window = v.window;
    if (!v || !window) return r;
    return [v convertRect:[window convertRectFromScreen:r] fromView:nil];
}
@end
