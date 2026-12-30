// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollView.h>
#import <AppKit/NSClipView.h>

@interface NSEvent (PearsScrollFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
                           deltaX:(double)deltaX deltaY:(double)deltaY
                          precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
@end

int main(void)
{
    NSScrollView *scrollView = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 240, 160)];
    NSView *document = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 480, 320)];
    scrollView.documentView = document;
    scrollView.hasVerticalScroller = YES;
    scrollView.hasHorizontalScroller = YES;
    scrollView.autohidesScrollers = YES;
    scrollView.borderType = NSBezelBorder;
    [scrollView scrollClipView:scrollView.contentView toPoint:NSMakePoint(4, 8)];
    NSEvent *wheel = [[NSEvent alloc]
        initPearsWithType:NSEventTypeScrollWheel keyCode:0
        location:NSMakePoint(10, 12) button:0 deltaX:6 deltaY:-3 precise:YES
        modifierFlags:NSEventModifierFlagShift];
    [scrollView.contentView scrollWheel:wheel];
    return scrollView.documentView == document &&
           scrollView.contentView != nil &&
           scrollView.contentView.superview == scrollView &&
           scrollView.contentView.bounds.origin.x == 10 &&
           scrollView.contentView.bounds.origin.y == 5 &&
           wheel.modifierFlags == NSEventModifierFlagShift &&
           wheel.scrollingDeltaX == 6 && wheel.scrollingDeltaY == -3 &&
           wheel.hasPreciseScrollingDeltas &&
           scrollView.hasVerticalScroller && scrollView.hasHorizontalScroller &&
           scrollView.autohidesScrollers && scrollView.borderType == NSBezelBorder &&
           scrollView.documentVisibleRect.size.width == 240 &&
           scrollView.documentVisibleRect.size.height == 160 ? 0 : 1;
}
