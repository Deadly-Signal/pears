// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSResponder.h>
#import <Foundation/NSString.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSValue.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsStatusItemTitleKey;
static char PearsStatusItemEnabledKey;
static char PearsStatusItemActionKey;
static char PearsStatusItemDoubleActionKey;
static char PearsStatusItemImageKey;
static char PearsStatusItemAlternateImageKey;
static char PearsStatusItemToolTipKey;
static char PearsStatusItemAutosaveNameKey;
static char PearsStatusItemDefaultAutosaveNameKey;
static char PearsStatusItemButtonKey;
static NSMapTable *PearsStatusItemTargets;

@interface NSStatusBar (PearsStatusItemChange)
- (void)pearsStatusItemDidChange:(NSStatusItem *)item;
- (void)pearsAttachStatusItemView:(NSView *)view;
@end

@interface NSStatusBarButton (PearsStatusItemBinding)
- (void)pearsBindStatusItem:(NSStatusItem *)item;
- (void)setMenu:(NSMenu *)menu;
- (void)setToolTip:(NSString *)toolTip;
@end

static NSMapTable *PearsStatusItemTargetMap(void)
{
    @synchronized ([NSStatusItem class]) {
        if (PearsStatusItemTargets == nil)
            PearsStatusItemTargets = [NSMapTable weakToWeakObjectsMapTable];
        return PearsStatusItemTargets;
    }
}

@implementation NSStatusItem

- (double)length { return _fLength; }
- (void)setLength:(double)value
{
    // Tahoe accepts any finite requested length. Negative lengths select a
    // content-sized mode; the status bar/button decide its rendered width.
    if (!isfinite(value))
        return;
    if (_fLength == value)
        return;
    double previousLength = _fLength;
    _fLength = value;
    if (previousLength > 0.0 && value <= 0.0)
        [_fStatusBar pearsStatusItemDidChange:self];
    else if (value > 0.0 || previousLength <= 0.0)
        [_fStatusBar pearsStatusItemDidChange:self];
}

- (NSMenu *)menu { return _statusItemMenu; }
- (void)setMenu:(NSMenu *)menu
{
    if (_statusItemMenu == menu)
        return;
    _statusItemMenu = menu;
    id button = self.button;
    SEL selector = @selector(setMenu:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(button, selector, menu);
}
- (signed char)isVisible { return _flags.visible; }
- (void)setVisible:(signed char)value
{
    unsigned int visible = value != 0;
    if (_flags.visible == visible)
        return;
    _flags.visible = visible;
    if (_fView != nil)
        [(NSView *)_fView setHidden:!visible];
    [self.button setState:(_flags.highlightMode && self.isEnabled &&
                          visible) ? 1 : 0];
    [_fStatusBar pearsStatusItemDidChange:self];
}
- (NSStatusBar *)statusBar { return _fStatusBar; }
- (NSStatusBarButton *)button
{
    NSStatusBarButton *button =
        objc_getAssociatedObject(self, &PearsStatusItemButtonKey);
    return button ?: ([_fView isKindOfClass:[NSStatusBarButton class]]
        ? (NSStatusBarButton *)_fView : nil);
}
- (NSView *)view
{
    return _flags.customView ? _fView : nil;
}
- (void)setView:(NSView *)view
{
    if (_fView == view && _flags.customView == (view != nil))
        return;

    NSView *oldView = self.view;
    NSStatusBarButton *button = self.button;
    if (oldView != nil && oldView != view && oldView.superview != nil)
        [oldView removeFromSuperview];
    if (button == nil && [_fView isKindOfClass:[NSStatusBarButton class]])
        button = (NSStatusBarButton *)_fView;
    if (view != nil && button.superview != nil)
        [button removeFromSuperview];
    if (button != nil)
        objc_setAssociatedObject(self, &PearsStatusItemButtonKey, button,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _fView = view ?: button;
    _flags.customView = view != nil;
    NSView *activeView = view ?: (NSView *)button;
    if (view == nil && button != nil) {
        button.title = self.title ?: @"";
        button.toolTip = self.toolTip;
        button.image = self.image;
        button.alternateImage = self.alternateImage;
        [button setMenu:self.menu];
        button.appearsDisabled = !self.isEnabled;
        [button setState:(_flags.highlightMode && self.isEnabled &&
                          self.isVisible) ? 1 : 0];
    }
    if (activeView != nil && _fStatusBar != nil)
        [_fStatusBar pearsAttachStatusItemView:activeView];
    if (view != nil) {
        SEL targetSelector = @selector(setTarget:);
        SEL actionSelector = @selector(setAction:);
        if ([view respondsToSelector:targetSelector])
            ((void (*)(id, SEL, id))objc_msgSend)(view, targetSelector, self.target);
        if ([view respondsToSelector:actionSelector])
            ((void (*)(id, SEL, SEL))objc_msgSend)(view, actionSelector, self.action);
    }
    [_fStatusBar pearsStatusItemDidChange:self];
    activeView.hidden = !_flags.visible;
}
- (NSString *)title
{
    return objc_getAssociatedObject(self, &PearsStatusItemTitleKey);
}
- (void)setTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsStatusItemTitleKey, [title copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id button = self.button;
    SEL selector = @selector(setTitle:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(button, selector, title ?: @"");
    [_fStatusBar pearsStatusItemDidChange:self];
}
- (NSString *)toolTip
{
    return objc_getAssociatedObject(self, &PearsStatusItemToolTipKey);
}
- (void)setToolTip:(NSString *)toolTip
{
    NSString *copiedToolTip = [toolTip copy];
    if (self.toolTip == copiedToolTip ||
        [self.toolTip isEqualToString:copiedToolTip])
        return;
    objc_setAssociatedObject(self, &PearsStatusItemToolTipKey, copiedToolTip,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id button = self.button;
    SEL selector = @selector(setToolTip:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(button, selector, copiedToolTip);
}
- (NSImage *)image
{
    return objc_getAssociatedObject(self, &PearsStatusItemImageKey);
}
- (void)setImage:(NSImage *)image
{
    if (self.image == image)
        return;
    objc_setAssociatedObject(self, &PearsStatusItemImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id button = self.button;
    SEL selector = @selector(setImage:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(button, selector, image);
    [_fStatusBar pearsStatusItemDidChange:self];
}
- (NSImage *)alternateImage
{
    return objc_getAssociatedObject(self, &PearsStatusItemAlternateImageKey);
}
- (void)setAlternateImage:(NSImage *)image
{
    if (self.alternateImage == image)
        return;
    objc_setAssociatedObject(self, &PearsStatusItemAlternateImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id button = self.button;
    SEL selector = @selector(setAlternateImage:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(button, selector, image);
    [_fStatusBar pearsStatusItemDidChange:self];
}
- (signed char)highlightMode { return _flags.highlightMode; }
- (void)setHighlightMode:(signed char)value
{
    BOOL enabled = value != 0;
    if (_flags.highlightMode == enabled)
        return;
    _flags.highlightMode = enabled;
    [self.button setState:(enabled && self.isEnabled && self.isVisible) ? 1 : 0];
    [_fStatusBar pearsStatusItemDidChange:self];
}
- (signed char)isEnabled
{
    id value = objc_getAssociatedObject(self, &PearsStatusItemEnabledKey);
    return value == nil ? 1 : [value boolValue];
}
- (void)setEnabled:(signed char)value
{
    if (self.isEnabled == (value != 0))
        return;
    objc_setAssociatedObject(self, &PearsStatusItemEnabledKey, @(value != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.button.appearsDisabled = value == 0;
    [self.button setState:(_flags.highlightMode && value != 0 &&
                          self.isVisible) ? 1 : 0];
    [_fStatusBar pearsStatusItemDidChange:self];
}
- (NSString *)autosaveName
{
    return objc_getAssociatedObject(self, &PearsStatusItemAutosaveNameKey);
}
- (void)setAutosaveName:(NSString *)name
{
    NSString *copy = [name copy];
    objc_setAssociatedObject(self, &PearsStatusItemAutosaveNameKey, copy,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSString *)defaultAutosaveName
{
    return objc_getAssociatedObject(self, &PearsStatusItemDefaultAutosaveNameKey);
}
- (id)target
{
    @synchronized ([NSStatusItem class]) {
        return [PearsStatusItemTargetMap() objectForKey:self];
    }
}
- (void)setTarget:(id)value
{
    @synchronized ([NSStatusItem class]) {
        NSMapTable *targets = PearsStatusItemTargetMap();
        if (value == nil)
            [targets removeObjectForKey:self];
        else
            [targets setObject:value forKey:self];
    }
    id button = _fView;
    if ([button isKindOfClass:[NSStatusBarButton class]])
        return;
    SEL selector = @selector(setTarget:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(button, selector, value);
}
- (SEL)action
{
    return (SEL)[objc_getAssociatedObject(self, &PearsStatusItemActionKey)
        pointerValue];
}
- (void)setAction:(SEL)value
{
    NSValue *wrapped = value == NULL ? nil : [NSValue valueWithPointer:value];
    objc_setAssociatedObject(self, &PearsStatusItemActionKey, wrapped,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id button = _fView;
    if ([button isKindOfClass:[NSStatusBarButton class]])
        return;
    SEL selector = @selector(setAction:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, SEL))objc_msgSend)(button, selector, value);
}
- (SEL)doubleAction
{
    return (SEL)[objc_getAssociatedObject(self, &PearsStatusItemDoubleActionKey)
        pointerValue];
}
- (void)setDoubleAction:(SEL)value
{
    if (self.doubleAction == value)
        return;
    NSValue *wrapped = value == NULL ? nil : [NSValue valueWithPointer:value];
    objc_setAssociatedObject(self, &PearsStatusItemDoubleActionKey, wrapped,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id button = _fView;
    SEL selector = @selector(setDoubleAction:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, SEL))objc_msgSend)(button, selector, value);
}

- (void)popUpStatusItemMenu:(NSMenu *)menu
{
    if (menu == nil || !self.isEnabled || !self.isVisible)
        return;

    NSView *button = (NSView *)_fView;
    NSStatusBarButton *statusButton = [button isKindOfClass:[NSStatusBarButton class]]
        ? (NSStatusBarButton *)button : nil;
    NSInteger priorState = statusButton.state;
    if (statusButton != nil)
        [statusButton setState:1];
    NSRect frame = button == nil ? NSZeroRect : [button frame];
    NSPoint anchor = NSMakePoint(NSMinX(frame), NSMaxY(frame));
    NSMenuItem *initialItem = nil;
    for (NSInteger index = 0; index < menu.numberOfItems; index++) {
        NSMenuItem *candidate = [menu itemAtIndex:index];
        if (candidate.enabled && !candidate.hidden && !candidate.separatorItem) {
            initialItem = candidate;
            break;
        }
    }
    (void)[menu popUpMenuPositioningItem:initialItem atLocation:anchor
                                  inView:button];
    if (statusButton != nil)
        [statusButton setState:priorState];
}

- (void)performClick:(id)sender
{
    if (!self.isEnabled || !self.isVisible)
        return;

    NSMenu *menu = self.menu;
    if (menu != nil) {
        [self popUpStatusItemMenu:menu];
        return;
    }

    id target = self.target;
    SEL action = self.action;
    if (target != nil && action != NULL && [target respondsToSelector:action]) {
        ((void (*)(id, SEL, id))objc_msgSend)(target, action,
                                               sender ?: (id)self);
        return;
    }
    if (action == NULL)
        return;
    NSApplication *application = [NSApplication sharedApplication];
    id responder = application.keyWindow.firstResponder;
    if (responder == nil)
        responder = application;
    for (id candidate = responder; candidate != nil; ) {
        if ([candidate respondsToSelector:action]) {
            ((void (*)(id, SEL, id))objc_msgSend)(candidate, action,
                                                   sender ?: (id)self);
            return;
        }
        candidate = [candidate respondsToSelector:@selector(nextResponder)]
            ? ((id (*)(id, SEL))objc_msgSend)(candidate,
                                              @selector(nextResponder)) : nil;
    }
    if ([application respondsToSelector:@selector(sendAction:to:from:)])
        (void)[application sendAction:action to:nil from:sender ?: (id)self];
}

- (void)pearsBindStatusBar:(NSStatusBar *)statusBar window:(NSWindow *)window
                    button:(NSStatusBarButton *)button
{
    _fStatusBar = statusBar;
    _fWindow = (NSStatusBarWindow *)window;
    _fView = button;
    objc_setAssociatedObject(self, &PearsStatusItemButtonKey, button,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _flags.visible = button != nil;
    if (button != nil) {
        [button pearsBindStatusItem:self];
        // The menu is owned by the status item and can be assigned before a
        // concrete bar button exists. Mirror it on every newly bound button.
        [button setMenu:self.menu];
        button.title = self.title ?: @"";
        button.toolTip = self.toolTip;
        button.image = self.image;
        button.alternateImage = self.alternateImage;
        button.doubleAction = self.doubleAction;
        button.appearsDisabled = !self.isEnabled;
        button.hidden = !_flags.visible;
        [button setState:(_flags.highlightMode && self.isEnabled &&
                          self.isVisible) ? 1 : 0];
    } else {
        objc_setAssociatedObject(self, &PearsStatusItemButtonKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

@end
