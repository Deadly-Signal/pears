// SPDX-License-Identifier: MIT
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <AppKit/NSFontManager.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSView.h>
#import <Foundation/NSDictionary.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsFontPanelMultipleKey;
static char PearsFontPanelEnabledKey;
static char PearsFontPanelTargetKey;
static char PearsFontPanelActionKey;
static char PearsFontPanelWorksWhenModalKey;
static char PearsFontPanelVisibleKey;
static char PearsFontPanelPreviewSelectionKey;
static NSFontPanel *PearsSharedFontPanel;

static BOOL PearsFontPanelFontsHaveSameSelection(id oldFont, id newFont)
{
    SEL familySelector = sel_registerName("familyName");
    SEL nameSelector = sel_registerName("fontName");
    SEL sizeSelector = sel_registerName("pointSize");
    if (oldFont == nil || newFont == nil)
        return oldFont == newFont;
    if (
        ![oldFont respondsToSelector:familySelector] ||
        ![newFont respondsToSelector:familySelector] ||
        ![oldFont respondsToSelector:nameSelector] ||
        ![newFont respondsToSelector:nameSelector] ||
        ![oldFont respondsToSelector:sizeSelector] ||
        ![newFont respondsToSelector:sizeSelector])
        return oldFont == newFont;

    id oldFamily = ((id (*)(id, SEL))objc_msgSend)(oldFont, familySelector);
    id newFamily = ((id (*)(id, SEL))objc_msgSend)(newFont, familySelector);
    id oldName = ((id (*)(id, SEL))objc_msgSend)(oldFont, nameSelector);
    id newName = ((id (*)(id, SEL))objc_msgSend)(newFont, nameSelector);
    CGFloat oldSize = ((CGFloat (*)(id, SEL))objc_msgSend)(oldFont, sizeSelector);
    CGFloat newSize = ((CGFloat (*)(id, SEL))objc_msgSend)(newFont, sizeSelector);

    BOOL sameFamily = oldFamily == newFamily ||
                      (oldFamily != nil && [oldFamily isEqual:newFamily]);
    BOOL sameName = oldName == newName ||
                    (oldName != nil && [oldName isEqual:newName]);
    return sameFamily && sameName && oldSize == newSize;
}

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

- (void)setDelegate:(id)delegate { _targetObject = delegate; }
- (id)delegate { return _targetObject; }

- (void)orderFront:(id)sender
{
    objc_setAssociatedObject(self, &PearsFontPanelVisibleKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    struct objc_super superInfo = { self, class_getSuperclass(object_getClass(self)) };
    ((void (*)(struct objc_super *, SEL, id))objc_msgSendSuper)(&superInfo, _cmd, sender);
}

- (void)orderOut:(id)sender
{
    objc_setAssociatedObject(self, &PearsFontPanelVisibleKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    struct objc_super superInfo = { self, class_getSuperclass(object_getClass(self)) };
    ((void (*)(struct objc_super *, SEL, id))objc_msgSendSuper)(&superInfo, _cmd, sender);
}

- (BOOL)isVisible
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsFontPanelVisibleKey);
    return value == nil ? NO : value.boolValue;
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
    if (!self.isEnabled) {
        return NO;
    }
    id target = self.target ?: _targetObject;
    SEL action = self.action;
    if (target == nil && action == NULL) {
        NSFontManager *manager = _manager;
        if (manager == nil) {
            Class managerClass = objc_getClass("NSFontManager");
            SEL sharedManager = sel_registerName("sharedFontManager");
            if (managerClass != Nil && [managerClass respondsToSelector:sharedManager])
                manager = ((id (*)(id, SEL))objc_msgSend)(managerClass, sharedManager);
            _manager = manager;
        }
        SEL modifyFont = sel_registerName("modifyFont:");
        if (manager != nil && [manager respondsToSelector:modifyFont]) {
            ((void (*)(id, SEL, id))objc_msgSend)(manager, modifyFont, self);
            return YES;
        }
        return NO;
    }
    if (target == nil || action == NULL || ![target respondsToSelector:action])
        return NO;
    ((void (*)(id, SEL, id))objc_msgSend)(target, action, self);
    return YES;
}

- (NSView *)accessoryView { return _accessoryView; }
- (void)setAccessoryView:(NSView *)view
{
    if (_accessoryView == view)
        return;
    NSView *oldView = _accessoryView;
    if (oldView.superview == self.contentView)
        [oldView removeFromSuperview];
    _accessoryView = view;
    if (view != nil && self.contentView != nil) {
        if (view.superview != nil)
            [view removeFromSuperview];
        [self.contentView addSubview:view];
    }
}

- (void)setPanelFont:(NSFont *)font isMultiple:(BOOL)isMultiple
{
    BOOL changed = self.isMultiple != isMultiple ||
                   !PearsFontPanelFontsHaveSameSelection(_selection, font);

    /*
     * Commit both pieces of selection state before notifying the target. A
     * target may synchronously inspect or change the panel from its action.
     * Keep the font manager's selection synchronized before delivering the
     * panel action, so delegates observing either object see one state.
     */
    _selection = font;
    objc_setAssociatedObject(self, &PearsFontPanelPreviewSelectionKey, font,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, "PearsFontPanelPreviewFont", font,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsFontPanelMultipleKey, @(isMultiple),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSFontManager *manager = _manager;
    if (manager == nil) {
        Class managerClass = objc_getClass("NSFontManager");
        SEL sharedManager = sel_registerName("sharedFontManager");
        if (managerClass != Nil && [managerClass respondsToSelector:sharedManager])
            manager = ((id (*)(id, SEL))objc_msgSend)(managerClass, sharedManager);
        _manager = manager;
    }
    SEL setSelectedFont = sel_registerName("setSelectedFont:isMultiple:");
    if (manager != nil && [manager respondsToSelector:setSelectedFont])
        ((void (*)(id, SEL, id, BOOL))objc_msgSend)(manager, setSelectedFont,
                                                    font, isMultiple);
    if (changed)
        [self sendAction];
}

- (NSFont *)panelFont
{
    return (NSFont *)_selection;
}

- (void)setPreviewFont:(NSFont *)font
{
    objc_setAssociatedObject(self, "PearsFontPanelPreviewFont", font,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (font != nil)
        objc_setAssociatedObject(self, &PearsFontPanelPreviewSelectionKey, font,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSFont *)previewFont
{
    NSFont *font = objc_getAssociatedObject(self, "PearsFontPanelPreviewFont");
    return font ?: self.panelFont;
}

- (void)_chooseFamily:(id)sender
{
    (void)sender;
    NSFont *font = self.previewFont;
    if (font != nil) [self setPanelFont:font isMultiple:NO];
}

- (void)_chooseFace:(id)sender { [self _chooseFamily:sender]; }
- (void)_chooseSize:(id)sender
{
    NSFont *font = self.previewFont;
    if (font == nil || ![sender respondsToSelector:@selector(doubleValue)]) {
        [self _chooseFamily:sender];
        return;
    }
    double size = ((double (*)(id, SEL))objc_msgSend)(
        sender, @selector(doubleValue));
    if (size <= 0.0)
        return;
    NSFont *resized = [[font class] fontWithName:font.fontName size:size];
    if (resized != nil)
        [self setPanelFont:resized isMultiple:NO];
}
- (void)_chooseSizeFromField:(id)sender { [self _chooseSize:sender]; }
- (void)_chooseSizeFromList:(id)sender { [self _chooseSize:sender]; }
- (void)_chooseSizeFromSlider:(id)sender { [self _chooseSize:sender]; }

- (void)_setAttributes:(NSDictionary *)attributes isMultiple:(BOOL)multiple
{
    NSFont *font = [self panelConvertFont:self.panelFont];
    id size = [attributes objectForKey:@"NSSize"];
    if ([size respondsToSelector:@selector(doubleValue)] && font != nil) {
        NSFont *resized = [[font class] fontWithName:font.fontName
                                                size:[size doubleValue]];
        if (resized != nil) font = resized;
    }
    [self setPanelFont:font isMultiple:multiple];
}

- (void)_setPreviewFont:(NSFont *)font
{
    [self setPreviewFont:font];
}

- (void)_setFont:(NSFont *)font
{
    [self setPanelFont:font isMultiple:NO];
}

- (void)_reflectFont
{
    [self setPreviewFont:self.panelFont];
}

- (void)_updateFontPreview
{
    [self _reflectFont];
}

- (void)_updateFontPreviewFont
{
    [self _reflectFont];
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
