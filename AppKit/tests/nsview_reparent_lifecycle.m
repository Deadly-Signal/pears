// SPDX-License-Identifier: MIT
// Focused hierarchy lifecycle checks; wire into the Objective-C host fixture set.
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>

@interface PearsLifecycleView : NSView
@property(nonatomic) NSUInteger willSuperview;
@property(nonatomic) NSUInteger didSuperview;
@property(nonatomic) NSUInteger willWindow;
@property(nonatomic) NSUInteger didWindow;
@end

@implementation PearsLifecycleView
- (void)viewWillMoveToSuperview:(NSView *)view
{
    (void)view;
    self.willSuperview++;
}
- (void)viewDidMoveToSuperview { self.didSuperview++; }
- (void)viewWillMoveToWindow:(NSWindow *)window
{
    (void)window;
    self.willWindow++;
}
- (void)viewDidMoveToWindow { self.didWindow++; }
@end

int main(void)
{
    NSWindow *first = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(0, 0, 200, 100)
                  styleMask:0 backing:NSBackingStoreBuffered defer:NO];
    NSWindow *second = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(0, 0, 200, 100)
                  styleMask:0 backing:NSBackingStoreBuffered defer:NO];
    PearsLifecycleView *firstRoot =
        [[PearsLifecycleView alloc] initWithFrame:NSMakeRect(0, 0, 200, 100)];
    PearsLifecycleView *secondRoot =
        [[PearsLifecycleView alloc] initWithFrame:NSMakeRect(0, 0, 200, 100)];
    PearsLifecycleView *moving =
        [[PearsLifecycleView alloc] initWithFrame:NSMakeRect(4, 5, 20, 10)];
    PearsLifecycleView *descendant =
        [[PearsLifecycleView alloc] initWithFrame:NSMakeRect(1, 2, 5, 5)];
    [first setContentView:firstRoot];
    [second setContentView:secondRoot];
    [firstRoot addSubview:moving];
    [moving addSubview:descendant];

    if (moving.window != first || descendant.window != first ||
        moving.nextResponder != firstRoot || descendant.nextResponder != moving)
        return 1;

    [secondRoot addSubview:moving];
    if (moving.superview != secondRoot || moving.window != second ||
        descendant.window != second || moving.nextResponder != secondRoot ||
        descendant.nextResponder != moving || [firstRoot.subviews containsObject:moving])
        return 2;
    if (moving.willWindow != 2 || moving.didWindow != 2 ||
        descendant.willWindow != 2 || descendant.didWindow != 2)
        return 3;

    PearsLifecycleView *replacement =
        [[PearsLifecycleView alloc] initWithFrame:NSMakeRect(0, 0, 200, 100)];
    [first setContentView:replacement];
    if (first.contentView != replacement || replacement.window != first ||
        firstRoot.window != nil || firstRoot.nextResponder != nil)
        return 4;

    // Moving a window's content root into another view must use the window's
    // root-removal path exactly once, then install ordinary parent responders.
    [secondRoot addSubview:replacement];
    if (first.contentView != nil || replacement.superview != secondRoot ||
        replacement.window != second || replacement.nextResponder != secondRoot)
        return 5;
    if (replacement.willWindow != 2 || replacement.didWindow != 2)
        return 6;
    return 0;
}
