// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSView.h>
#import <Foundation/NSString.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSValue.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsStatusItemTitleKey;
static char PearsStatusItemEnabledKey;
static char PearsStatusItemActionKey;
static NSMapTable *PearsStatusItemTargets;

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
    if (isfinite(value) && value >= -1.0)
        _fLength = value;
}

- (NSMenu *)menu { return _statusItemMenu; }
- (void)setMenu:(NSMenu *)menu
{
    if (_statusItemMenu == menu)
        return;
    _statusItemMenu = menu;
    id button = _fView;
    SEL selector = @selector(setMenu:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(button, selector, menu);
}
- (signed char)isVisible { return _flags.visible; }
- (void)setVisible:(signed char)value { _flags.visible = value != 0; }
- (NSStatusBar *)statusBar { return _fStatusBar; }
- (NSStatusBarButton *)button { return (NSStatusBarButton *)_fView; }
- (NSString *)title
{
    return objc_getAssociatedObject(self, &PearsStatusItemTitleKey);
}
- (void)setTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsStatusItemTitleKey, [title copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (signed char)isEnabled
{
    id value = objc_getAssociatedObject(self, &PearsStatusItemEnabledKey);
    return value == nil ? 1 : [value boolValue];
}
- (void)setEnabled:(signed char)value
{
    objc_setAssociatedObject(self, &PearsStatusItemEnabledKey, @(value != 0),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
    SEL selector = @selector(setAction:);
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, SEL))objc_msgSend)(button, selector, value);
}

- (void)popUpStatusItemMenu:(NSMenu *)menu
{
    if (menu == nil || !self.isEnabled || !self.isVisible)
        return;

    NSView *button = (NSView *)_fView;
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
    if (target != nil && action != NULL && [target respondsToSelector:action])
        ((void (*)(id, SEL, id))objc_msgSend)(target, action,
                                               sender ?: (id)self);
}

@end
