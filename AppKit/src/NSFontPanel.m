// SPDX-License-Identifier: MIT
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsFontPanelMultipleKey;
static char PearsFontPanelEnabledKey;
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

- (NSView *)accessoryView { return _accessoryView; }
- (void)setAccessoryView:(NSView *)view
{
    _accessoryView = view;
}

- (void)setPanelFont:(NSFont *)font isMultiple:(BOOL)isMultiple
{
    _selection = font;
    objc_setAssociatedObject(self, &PearsFontPanelMultipleKey, @(isMultiple),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // TODO: Reflect font attributes in the panel controls and notify the target.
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
