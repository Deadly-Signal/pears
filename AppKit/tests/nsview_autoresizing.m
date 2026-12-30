// SPDX-License-Identifier: MIT
// Target fixture for NSView autoresizing-mask distribution.
#import <AppKit/NSView.h>
#import <objc/runtime.h>
#include <math.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

static int has_ivar(const char *name, ptrdiff_t offset, const char *encoding)
{
    Ivar ivar = class_getInstanceVariable([NSView class], name);
    return ivar != NULL && ivar_getOffset(ivar) == offset &&
        strcmp(ivar_getTypeEncoding(ivar), encoding) == 0;
}

static int has_tahoe_view_layout(void)
{
    unsigned int count = 0;
    Ivar *ivars = class_copyIvarList([NSView class], &count);
    int matches = class_getInstanceSize([NSView class]) == 536 && count == 137 &&
        has_ivar("_trackingAreaHelper", 0x20, "@\"_NSTrackingAreaViewHelper\"") &&
        has_ivar("_frame", 0x48,
            "{CGRect=\"origin\"{CGPoint=\"x\"d\"y\"d}"
            "\"size\"{CGSize=\"width\"d\"height\"d}}") &&
        has_ivar("_appkitManagesLayer", 0xa8, "b1") &&
        has_ivar("_updateLayerHandler", 0x180, "@?") &&
        has_ivar("_drawingCalloutDependencyContexts", 0x210, "@\"NSArray\"");
    free(ivars);
    return matches;
}

int main(void)
{
    if (!has_tahoe_view_layout())
        return 7;
    NSView *disabledParent = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSView *disabledChild = [[NSView alloc]
        initWithFrame:NSMakeRect(10, 20, 30, 40)];
    disabledChild.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [disabledParent addSubview:disabledChild];
    if (!disabledParent.autoresizesSubviews)
        return 8;
    disabledParent.autoresizesSubviews = NO;
    [disabledParent setBoundsSize:NSMakeSize(200, 200)];
    if (disabledParent.autoresizesSubviews ||
        !NSEqualRects(disabledChild.frame, NSMakeRect(10, 20, 30, 40)))
        return 8;
    disabledParent.autoresizesSubviews = YES;
    [disabledParent setBoundsSize:NSMakeSize(300, 300)];
    if (!NSEqualRects(disabledChild.frame, NSMakeRect(10, 20, 130, 140)))
        return 8;

    NSView *scrollParent = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSView *scrollChild = [[NSView alloc]
        initWithFrame:NSMakeRect(10, 20, 20, 30)];
    scrollChild.autoresizingMask = NSViewMinXMargin | NSViewWidthSizable |
        NSViewMaxXMargin | NSViewMinYMargin | NSViewHeightSizable |
        NSViewMaxYMargin;
    [scrollParent addSubview:scrollChild];
    [scrollParent setBoundsOrigin:NSMakePoint(25, 31)];
    NSRect frame = scrollChild.frame;
    if (frame.origin.x != 10 || frame.origin.y != 20 ||
        frame.size.width != 20 || frame.size.height != 30)
        return 1;

    NSView *parent = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSView *proportional = [[NSView alloc]
        initWithFrame:NSMakeRect(10, 20, 20, 30)];
    proportional.autoresizingMask = NSViewMinXMargin | NSViewWidthSizable |
        NSViewMaxXMargin | NSViewMinYMargin | NSViewHeightSizable |
        NSViewMaxYMargin;
    [parent addSubview:proportional];
    NSView *grandchild = [[NSView alloc]
        initWithFrame:NSMakeRect(2, 3, 4, 5)];
    grandchild.autoresizingMask = NSViewWidthSizable;
    [proportional addSubview:grandchild];

    [parent setBounds:NSMakeRect(5, 7, 200, 200)];
    frame = proportional.frame;
    if (frame.origin.x != 20 || frame.origin.y != 40 ||
        frame.size.width != 40 || frame.size.height != 60)
        return 1;
    if (proportional.bounds.size.width != 40 || proportional.bounds.size.height != 60)
        return 2;
    frame = grandchild.frame;
    if (frame.origin.x != 2 || frame.size.width != 24)
        return 2;

    NSView *fixedOrigin = [[NSView alloc]
        initWithFrame:NSMakeRect(3, 4, 10, 12)];
    fixedOrigin.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [parent addSubview:fixedOrigin];
    [parent setBoundsSize:NSMakeSize(250, 240)];
    frame = proportional.frame;
    if (fabs(frame.origin.x - 23.75) > 1e-9 ||
        fabs(frame.origin.y - 46.6) > 1e-9 ||
        frame.size.width != 50 || frame.size.height != 72)
        return 3;
    frame = fixedOrigin.frame;
    if (frame.origin.x != 3 || frame.origin.y != 4 ||
        frame.size.width != 60 || frame.size.height != 52)
        return 4;

    NSView *fixed = [[NSView alloc] initWithFrame:NSMakeRect(1, 2, 8, 9)];
    [parent addSubview:fixed];
    [parent setBoundsSize:NSMakeSize(280, 270)];
    frame = fixed.frame;
    if (frame.origin.x != 1 || frame.origin.y != 2 ||
        frame.size.width != 8 || frame.size.height != 9)
        return 5;

    NSView *zeroParent = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    NSView *zeroSegments = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    zeroSegments.autoresizingMask = NSViewMinXMargin | NSViewWidthSizable |
        NSViewMaxXMargin | NSViewMinYMargin | NSViewHeightSizable |
        NSViewMaxYMargin;
    [zeroParent addSubview:zeroSegments];
    [zeroParent setBoundsSize:NSMakeSize(90, 60)];
    frame = zeroSegments.frame;
    if (frame.origin.x != 30 || frame.origin.y != 20 ||
        frame.size.width != 30 || frame.size.height != 20)
        return 6;
    return 0;
}
