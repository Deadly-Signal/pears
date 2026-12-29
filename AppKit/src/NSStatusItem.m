// SPDX-License-Identifier: MIT
#import <AppKit/NSStatusItem.h>
#import <Foundation/NSString.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsStatusItemTitleKey;
static char PearsStatusItemEnabledKey;
static char PearsStatusItemTargetKey;
static char PearsStatusItemActionKey;

@implementation NSStatusItem

- (double)length { return _fLength; }
- (void)setLength:(double)value
{
    if (isfinite(value) && value >= -1.0)
        _fLength = value;
}

- (NSMenu *)menu { return _statusItemMenu; }
- (void)setMenu:(NSMenu *)menu { _statusItemMenu = menu; }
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
    return objc_getAssociatedObject(self, &PearsStatusItemTargetKey);
}
- (void)setTarget:(id)value
{
    objc_setAssociatedObject(self, &PearsStatusItemTargetKey, value,
                             OBJC_ASSOCIATION_ASSIGN);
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
}

// TODO: Integrate status-item visibility, button rendering, and menu tracking
// with the window server and menu event system.

@end
