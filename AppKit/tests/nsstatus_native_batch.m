// SPDX-License-Identifier: MIT
// Covers status item ordering, custom-view routing, and responder-chain actions.
#import <AppKit/NSApplication.h>
#import <AppKit/NSResponder.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSView.h>
#import <objc/message.h>

@interface StatusNativeTarget : NSResponder
@property (nonatomic) NSUInteger calls;
- (void)activate:(id)sender;
@end

@implementation StatusNativeTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.calls++;
}
@end

@interface StatusNativeControl : NSView
@property (nonatomic, assign) id target;
@property (nonatomic) SEL action;
- (void)performAction:(id)sender;
@end

@implementation StatusNativeControl
- (void)performAction:(id)sender
{
    if ([self.target respondsToSelector:self.action])
        ((void (*)(id, SEL, id))objc_msgSend)(self.target, self.action, sender);
}
@end

int main(void)
{
    NSStatusBar *bar = [[NSStatusBar alloc] init];
    NSStatusItem *first = [bar statusItemWithLength:31.0];
    NSStatusItem *second = [bar statusItemWithLength:47.0];
    if (bar == nil || first == nil || second == nil ||
        [bar statusItemAtIndex:0] != first || [bar statusItemAtIndex:1] != second)
        return 1;

    StatusNativeTarget *target = [[StatusNativeTarget alloc] init];
    NSWindow *keyWindow = [NSApplication sharedApplication].keyWindow;
    NSResponder *priorResponder = keyWindow.firstResponder;
    (void)[keyWindow makeFirstResponder:target];
    first.target = nil;
    first.action = @selector(activate:);
    [first performClick:first.button];
    (void)[keyWindow makeFirstResponder:priorResponder];
    if (target.calls != 1)
        return 2;

    StatusNativeControl *custom = [[StatusNativeControl alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 57.0, 19.0)];
    second.view = custom;
    second.target = target;
    second.action = @selector(activate:);
    if (custom.target != target || custom.action != @selector(activate:) ||
        custom.superview == nil || NSWidth(custom.frame) != 57.0)
        return 3;
    [custom performAction:custom];
    if (target.calls != 2)
        return 4;

    [bar removeStatusItem:first];
    if (bar.numberOfStatusItems != 1 || [bar statusItemAtIndex:0] != second ||
        first.statusBar != nil)
        return 5;
    [bar removeStatusItem:second];
    if (bar.numberOfStatusItems != 0 || second.statusBar != nil)
        return 6;
    return 0;
}
