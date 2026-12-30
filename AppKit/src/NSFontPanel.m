// SPDX-License-Identifier: MIT
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsFontPanelMultipleKey;
static char PearsFontPanelEnabledKey;
static char PearsFontPanelTargetKey;
static char PearsFontPanelActionKey;
static char PearsFontPanelWorksWhenModalKey;
static NSFontPanel *PearsSharedFontPanel;

@implementation NSFontPanel

+ (instancetype)sharedFontPanel
{
    @synchronized(self) {
        if (PearsSharedFontPanel == nil)
            PearsSharedFontPanel = [[self alloc] init];
        return PearsSharedFontPanel;
    }
}

+ (BOOL)sharedFontPanelExists
{
    @synchronized(self) { return PearsSharedFontPanel != nil; }
}

- (BOOL)isEnabled
{
    NSNumber *enabled = objc_getAssociatedObject(self, &PearsFontPanelEnabledKey);
    return enabled == nil ? YES : enabled.boolValue;
}

- (void)setEnabled:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsFontPanelEnabledKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)worksWhenModal
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsFontPanelWorksWhenModalKey);
    return value != nil && value.boolValue;
}

- (void)setWorksWhenModal:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsFontPanelWorksWhenModalKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (id)target
{
    return objc_getAssociatedObject(self, &PearsFontPanelTargetKey);
}

- (void)setTarget:(id)target
{
    objc_setAssociatedObject(self, &PearsFontPanelTargetKey, target,
                             OBJC_ASSOCIATION_ASSIGN);
}

- (SEL)action
{
    NSString *name = objc_getAssociatedObject(self, &PearsFontPanelActionKey);
    return name == nil ? NULL : sel_registerName(name.UTF8String);
}

- (void)setAction:(SEL)action
{
    NSString *name = action == NULL ? nil : @(sel_getName(action));
    objc_setAssociatedObject(self, &PearsFontPanelActionKey, name,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (BOOL)sendAction
{
    id target = self.target;
    SEL action = self.action;
    if (target == nil || action == NULL || ![target respondsToSelector:action])
        return NO;
    ((void (*)(id, SEL, id))objc_msgSend)(target, action, self);
    return YES;
}

- (NSView *)accessoryView { return _accessoryView; }
- (void)setAccessoryView:(NSView *)view
{
    _accessoryView = view;
}

- (void)setPanelFont:(NSFont *)font isMultiple:(BOOL)isMultiple
{
    /*
     * Tahoe treats a font selection as changed when its family, face, or size
     * changes, not merely when the object identity changes. For nil or objects
     * without the NSFont query surface, preserve the safe identity behavior.
     */
    BOOL changed = _selection != font || self.isMultiple != isMultiple;
    if (_selection != nil && font != nil &&
        [_selection respondsToSelector:sel_registerName("familyName")] &&
        [(id)font respondsToSelector:sel_registerName("familyName")] &&
        [_selection respondsToSelector:sel_registerName("fontName")] &&
        [(id)font respondsToSelector:sel_registerName("fontName")] &&
        [_selection respondsToSelector:sel_registerName("pointSize")] &&
        [(id)font respondsToSelector:sel_registerName("pointSize")]) {
        id oldFamily = ((id (*)(id, SEL))objc_msgSend)(
            _selection, sel_registerName("familyName"));
        id newFamily = ((id (*)(id, SEL))objc_msgSend)(
            font, sel_registerName("familyName"));
        id oldName = ((id (*)(id, SEL))objc_msgSend)(
            _selection, sel_registerName("fontName"));
        id newName = ((id (*)(id, SEL))objc_msgSend)(
            font, sel_registerName("fontName"));
        CGFloat oldSize = ((CGFloat (*)(id, SEL))objc_msgSend)(
            _selection, sel_registerName("pointSize"));
        CGFloat newSize = ((CGFloat (*)(id, SEL))objc_msgSend)(
            font, sel_registerName("pointSize"));
        changed = self.isMultiple != isMultiple ||
                  !((oldFamily == newFamily || [oldFamily isEqual:newFamily]) &&
                    (oldName == newName || [oldName isEqual:newName]) &&
                    oldSize == newSize);
    }
    _selection = font;
    objc_setAssociatedObject(self, &PearsFontPanelMultipleKey, @(isMultiple),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (changed)
        [self sendAction];
}

- (NSFont *)panelFont
{
    return (NSFont *)_selection;
}

- (BOOL)isMultiple
{
    NSNumber *multiple = objc_getAssociatedObject(self, &PearsFontPanelMultipleKey);
    return multiple != nil && multiple.boolValue;
}

- (NSFont *)panelConvertFont:(NSFont *)font
{
    if (font == nil)
        return nil;

    Class managerClass = objc_getClass("NSFontManager");
    SEL sharedManager = sel_registerName("sharedFontManager");
    SEL convertFont = sel_registerName("convertFont:");
    if (managerClass == Nil || ![managerClass respondsToSelector:sharedManager])
        return font;

    id manager = ((id (*)(id, SEL))objc_msgSend)(managerClass, sharedManager);
    if (manager == nil || ![manager respondsToSelector:convertFont])
        return font;
    return ((id (*)(id, SEL, id))objc_msgSend)(manager, convertFont, font);
}

@end
