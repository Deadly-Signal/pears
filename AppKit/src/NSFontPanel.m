// SPDX-License-Identifier: MIT
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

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
    (void)PearsFontPanelEnabledKey;
    return YES;
}

- (void)setEnabled:(BOOL)value
{
    (void)value;
}

- (NSView *)accessoryView { return _accessoryView; }
- (void)setAccessoryView:(NSView *)view { _accessoryView = view; }

- (void)setPanelFont:(NSFont *)font isMultiple:(BOOL)isMultiple
{
    _selection = font;
    objc_setAssociatedObject(self, &PearsFontPanelMultipleKey, @(isMultiple),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // TODO: Coordinate font selection with NSFontManager and update the font UI.
}

- (NSFont *)panelConvertFont:(NSFont *)font
{
    // TODO: Apply selected panel traits/attributes through NSFontManager.
    return font;
}

@end
