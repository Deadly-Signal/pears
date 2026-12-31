// SPDX-License-Identifier: MIT
#import <AppKit/NSAppKitGeometryConversions.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSScreen.h>

@implementation NSAppKitGeometryConversions
+ (instancetype)defaultConversions { static NSAppKitGeometryConversions *value; if (!value) value = [[self alloc] init]; return value; }
- (NSPoint)convertPoint:(NSPoint)p fromView:(NSView *)v toView:(NSView *)d { return [v convertPoint:p toView:d]; }
- (NSPoint)convertPoint:(NSPoint)p fromView:(NSView *)v toWindow:(NSWindow *)w { return [w convertPointFromScreen:[[v window] convertPointToScreen:[v convertPoint:p toView:nil]]]; }
- (NSPoint)convertPoint:(NSPoint)p fromWindow:(NSWindow *)w toView:(NSView *)v {
    NSPoint screenPoint = [w convertPointToScreen:p];
    NSPoint targetWindowPoint = [v.window convertPointFromScreen:screenPoint];
    return [v convertPoint:targetWindowPoint fromView:nil];
}
- (NSPoint)convertPoint:(NSPoint)p fromWindow:(NSWindow *)s toWindow:(NSWindow *)d { return [d convertPointFromScreen:[s convertPointToScreen:p]]; }
- (NSPoint)convertPoint:(NSPoint)p fromWindowToScreen:(NSScreen *)s { (void)s; // TODO: The Tahoe selector omits its source window; resolve through configured conversion context.
    return p;
}
- (NSPoint)convertPoint:(NSPoint)p fromViewToScreen:(NSScreen *)s { (void)s; // TODO: The Tahoe selector omits its source view; resolve through configured conversion context.
    return p;
}
- (NSPoint)convertPoint:(NSPoint)p fromScreenToWindow:(NSWindow *)w { return [w convertPointFromScreen:p]; }
- (NSPoint)convertPoint:(NSPoint)p fromScreenToView:(NSView *)v { return [v convertPoint:[v.window convertPointFromScreen:p] fromView:nil]; }
- (NSRect)convertRect:(NSRect)r fromView:(NSView *)v toView:(NSView *)d { return [v convertRect:r toView:d]; }
- (NSRect)convertRect:(NSRect)r fromView:(NSView *)v toWindow:(NSWindow *)w {
    NSRect windowRect = [v convertRect:r toView:nil];
    NSRect screenRect = [v.window convertRectToScreen:windowRect];
    return [w convertRectFromScreen:screenRect];
}
- (NSRect)convertRect:(NSRect)r fromWindow:(NSWindow *)w toView:(NSView *)v {
    NSRect screenRect = [w convertRectToScreen:r];
    NSRect targetWindowRect = [v.window convertRectFromScreen:screenRect];
    return [v convertRect:targetWindowRect fromView:nil];
}
- (NSRect)convertRect:(NSRect)r fromWindow:(NSWindow *)s toWindow:(NSWindow *)d {
    return [d convertRectFromScreen:[s convertRectToScreen:r]];
}
- (NSRect)convertRect:(NSRect)r fromWindowToScreen:(NSScreen *)s { (void)s; // TODO: The Tahoe selector omits its source window; resolve through configured conversion context.
    return r;
}
- (NSRect)convertRect:(NSRect)r fromScreenToWindow:(NSWindow *)w { return [w convertRectFromScreen:r]; }
- (NSRect)convertRect:(NSRect)r fromViewToScreen:(NSScreen *)s { (void)s; // TODO: The Tahoe selector omits its source view; resolve through configured conversion context.
    return r;
}
- (NSRect)convertRect:(NSRect)r fromScreenToView:(NSView *)v { return [v convertRect:r fromView:nil]; }
@end
