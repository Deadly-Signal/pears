// SPDX-License-Identifier: MIT
#import <AppKit/NSComboBoxWindow.h>
#import <AppKit/NSComboBoxCell.h>
#import <AppKit/NSView.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSComboBoxWindowShownAboveKey;

@implementation NSComboBoxWindow
- (instancetype)initWithContentRect:(NSRect)rect comboBoxCell:(NSComboBoxCell *)cell
{
    self = [super initWithContentRect:rect styleMask:0 backing:NSBackingStoreBuffered defer:NO];
    if (self != nil) {
        _comboBoxCell = cell;
        [self _commonAwake];
    }
    return self;
}
- (signed char)worksWhenModal { return YES; }
- (signed char)canBecomeKeyWindow { return YES; }
- (signed char)canBecomeVisibleWithoutLogin { return YES; }
- (signed char)hasShadow { return YES; }
- (unsigned long long)shadowOptions { return 0; }
- (void)_commonAwake
{
    ((void (*)(id, SEL, BOOL))objc_msgSend)(self,
        sel_registerName("setReleasedWhenClosed:"), NO);
}
- (void)_attachToParentWindow
{
    NSView *controlView = (NSView *)_comboBoxCell.controlView;
    NSWindow *parent = controlView.window;
    if (parent == nil || parent == _attachedToParent) return;
    [self _detachFromParentWindow];
    _attachedToParent = parent;
    ((void (*)(id, SEL, id, long long))objc_msgSend)(parent,
        sel_registerName("addChildWindow:ordered:"), self, 1);
}
- (void)_detachFromParentWindow
{
    if (_attachedToParent != nil) {
        ((void (*)(id, SEL, id))objc_msgSend)(_attachedToParent,
            sel_registerName("removeChildWindow:"), self);
        _attachedToParent = nil;
    }
}
- (void)setShownAboveComboBox:(signed char)shown
{
    objc_setAssociatedObject(self, &NSComboBoxWindowShownAboveKey, @(shown != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_attachedToParent != nil) {
        SEL orderSelector = sel_registerName("orderWindow:relativeTo:");
        if ([self respondsToSelector:orderSelector])
            ((void (*)(id, SEL, long long, NSInteger))objc_msgSend)(
                self, orderSelector, shown ? 1 : -1,
                ((NSInteger (*)(id, SEL))objc_msgSend)(
                    _attachedToParent, sel_registerName("windowNumber")));
    }
}
- (void)makeKeyAndOrderFront:(id)sender
{
    [self _attachToParentWindow];
    [super makeKeyAndOrderFront:sender];
}
- (void)orderFront:(id)sender
{
    [self _attachToParentWindow];
    [super orderFront:sender];
}
- (void)orderOut:(id)sender
{
    [self _detachFromParentWindow];
    [super orderOut:sender];
}
@end
