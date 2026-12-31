// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSAccessibilityElement.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSTextView.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSNumber.h>

static NSRect PearsAccessibilityScreenFrame(NSView *view)
{
    NSWindow *window = view.window;
    if (window == nil)
        return view.frame;
    return [window convertRectToScreen:[view convertRect:view.bounds toView:nil]];
}

@implementation NSView (PearsAccessibility)
- (id)accessibilityRole { return NSAccessibilityGroupRole; }
- (id)accessibilityLabel { return nil; }
- (id)accessibilityTitle { return nil; }
- (id)accessibilityValue { return nil; }
- (id)accessibilityHelp { return nil; }
- (signed char)isAccessibilityElement { return 1; }
- (signed char)isAccessibilityEnabled
{
    return !self.hiddenOrHasHiddenAncestor;
}
- (signed char)isAccessibilityFocused
{
    NSWindow *window = self.window;
    return window != nil && window.firstResponder == self;
}
- (id)accessibilityParent { return self.superview ?: self.window; }
- (NSArray *)accessibilityChildren { return self.subviews ?: @[]; }
- (NSArray *)accessibilityChildrenInNavigationOrder { return self.subviews ?: @[]; }
- (NSRect)accessibilityFrame { return PearsAccessibilityScreenFrame(self); }
- (NSRect)accessibilityFrameInParentSpace { return self.frame; }
- (NSPoint)accessibilityActivationPoint
{
    NSRect frame = self.accessibilityFrame;
    return NSMakePoint(NSMidX(frame), NSMidY(frame));
}
- (id)accessibilityWindow { return self.window; }
- (id)accessibilityTopLevelUIElement { return self.window; }
- (id)accessibilityHitTest:(NSPoint)screenPoint
{
    NSWindow *window = self.window;
    if (window == nil || !NSPointInRect(screenPoint, self.accessibilityFrame))
        return nil;
    NSPoint windowPoint = [window convertPointFromScreen:screenPoint];
    NSPoint localPoint = [self convertPoint:windowPoint fromView:nil];
    NSView *hit = [self hitTest:localPoint];
    return hit ?: self;
}
- (signed char)accessibilityPerformPress
{
    if ([self respondsToSelector:@selector(performClick:)]) {
        ((void (*)(id, SEL, id))[self methodForSelector:@selector(performClick:)])
            (self, @selector(performClick:), nil);
        return 1;
    }
    return 0;
}
@end

@implementation NSWindow (PearsAccessibility)
- (id)accessibilityRole { return NSAccessibilityWindowRole; }
- (id)accessibilityTitle { return self.title ?: @""; }
- (id)accessibilityLabel { return self.title ?: @""; }
- (id)accessibilityValue { return self.title ?: @""; }
- (id)accessibilityParent { return NSApp; }
- (NSArray *)accessibilityChildren
{
    return self.contentView != nil ? @[self.contentView] : @[];
}
- (id)accessibilityWindow { return self; }
- (id)accessibilityTopLevelUIElement { return self; }
- (NSRect)accessibilityFrame { return self.frame; }
- (signed char)isAccessibilityFocused { return self.isKeyWindow; }
- (signed char)isAccessibilityEnabled { return !self.isMiniaturized; }
- (id)accessibilityFocusedUIElement { return self.firstResponder; }
- (id)accessibilityHitTest:(NSPoint)point
{
    if (!NSPointInRect(point, self.frame))
        return nil;
    NSView *content = self.contentView;
    if (content == nil)
        return self;
    return [content accessibilityHitTest:point] ?: self;
}
- (signed char)accessibilityPerformRaise
{
    [self orderFront:nil];
    return 1;
}
- (signed char)accessibilityPerformConfirm
{
    [self makeKeyAndOrderFront:nil];
    return 1;
}
- (signed char)accessibilityPerformMinimize
{
    [self miniaturize:nil];
    return 1;
}
- (signed char)accessibilityPerformZoom
{
    [self zoom:nil];
    return 1;
}
- (signed char)accessibilityPerformClose
{
    [self performClose:nil];
    return 1;
}
@end

@implementation NSApplication (PearsAccessibility)
- (id)accessibilityRole { return NSAccessibilityApplicationRole; }
- (id)accessibilityLabel { return @"Application"; }
- (id)accessibilityTitle { return @"Application"; }
- (id)accessibilityParent { return nil; }
- (id)accessibilityTopLevelUIElement { return self; }
- (NSArray *)accessibilityChildren
{
    return self.orderedWindows ?: @[];
}
- (id)accessibilityFocusedUIElement
{
    NSWindow *window = self.keyWindow;
    return window.firstResponder ?: window;
}
@end

@implementation NSTextField (PearsAccessibility)
- (id)accessibilityRole { return NSAccessibilityTextFieldRole; }
- (id)accessibilityLabel { return self.accessibilityTitle ?: self.stringValue; }
- (id)accessibilityValue { return self.stringValue; }
- (id)accessibilityHelp { return @""; }
@end

@implementation NSTextView (PearsAccessibility)
- (id)accessibilityRole { return NSAccessibilityTextAreaRole; }
- (id)accessibilityValue
{
    return [self respondsToSelector:@selector(string)]
        ? ((id (*)(id, SEL))[self methodForSelector:@selector(string)])
              (self, @selector(string)) : @"";
}
@end

@implementation NSImage (PearsAccessibility)
- (id)accessibilityRole { return NSAccessibilityImageRole; }
- (id)accessibilityLabel { return self.accessibilityDescription ?: @""; }
- (id)accessibilityTitle { return self.accessibilityDescription ?: @""; }
@end

@implementation NSMenu (PearsAccessibility)
- (id)accessibilityRole { return NSAccessibilityMenuRole; }
- (id)accessibilityLabel { return self.title ?: @""; }
- (id)accessibilityTitle { return self.title ?: @""; }
- (NSArray *)accessibilityChildren { return self.itemArray ?: @[]; }
- (id)accessibilityParent { return self.supermenu; }
@end

@implementation NSMenuItem (PearsAccessibility)
- (id)accessibilityRole { return NSAccessibilityMenuItemRole; }
- (id)accessibilityLabel { return self.title ?: @""; }
- (id)accessibilityTitle { return self.title ?: @""; }
- (id)accessibilityValue { return @(self.state != 0); }
- (signed char)isAccessibilityEnabled { return self.enabled; }
- (signed char)isAccessibilitySelected { return self.state != 0; }
- (id)accessibilityParent { return self.menu; }
- (NSArray *)accessibilityChildren
{
    return self.submenu != nil ? self.submenu.itemArray : @[];
}
- (signed char)accessibilityPerformPress
{
    if (!self.enabled)
        return 0;
    [self.menu performActionForItemAtIndex:[self.menu indexOfItem:self]];
    return 1;
}
@end
