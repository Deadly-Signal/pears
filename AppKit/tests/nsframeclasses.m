// SPDX-License-Identifier: MIT
#import <AppKit/NSFrameView.h>
#import <AppKit/NSNextStepFrame.h>
#import <AppKit/NSWindow.h>
#include <assert.h>
#include <math.h>

static void assert_rect_equal(NSRect actual, NSRect expected)
{
    assert(fabs(actual.origin.x - expected.origin.x) < 0.001);
    assert(fabs(actual.origin.y - expected.origin.y) < 0.001);
    assert(fabs(actual.size.width - expected.size.width) < 0.001);
    assert(fabs(actual.size.height - expected.size.height) < 0.001);
}

int main(void)
{
    NSRect content = NSMakeRect(20.0, 30.0, 400.0, 250.0);
    NSRect frame = [NSFrameView frameRectForContentRect:content
                                              styleMask:NSWindowStyleMaskTitled];
    assert_rect_equal([NSFrameView contentRectForFrameRect:frame
                                                 styleMask:NSWindowStyleMaskTitled],
                      content);

    frame = [NSNextStepFrame frameRectForContentRect:content
                                           styleMask:NSWindowStyleMaskTitled];
    assert_rect_equal([NSNextStepFrame contentRectForFrameRect:frame
                                                     styleMask:NSWindowStyleMaskTitled],
                      content);
    return 0;
}
