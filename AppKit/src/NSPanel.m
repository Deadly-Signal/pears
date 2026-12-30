// SPDX-License-Identifier: MIT
#import <AppKit/NSPanel.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>

// Keep the selected panel state out of the instance layout, matching Tahoe's
// zero-ivar NSPanel class while its superclass owns the actual window state.
static char PearsFloatingPanelKey;
static char PearsBecomesKeyOnlyIfNeededKey;
static char PearsWorksWhenModalKey;

enum {
    PearsPanelUtilityWindowMask = 1UL << 4,
    PearsPanelHUDWindowMask = 1UL << 13,
    PearsPanelHUDUnsupportedStyleMask = (1UL << 4) | (1UL << 6) |
                                         (1UL << 12),
    PearsPanelUnifiedTitleAndToolbarMask = 1UL << 12
};

static BOOL PearsPanelState(id panel, const void *key)
{
    NSNumber *value = objc_getAssociatedObject(panel, key);
    return value != nil && [value boolValue];
}

static void PearsSetPanelState(id panel, const void *key, BOOL enabled)
{
    objc_setAssociatedObject(panel, key, @(enabled), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSPanel

+ (NSWindowStyleMask)_validateStyleMask:(NSWindowStyleMask)mask
{
    // Tahoe drops unified title/toolbars on every utility window, even when
    // that is the only style bit being corrected.
    if (mask & PearsPanelUtilityWindowMask)
        mask &= ~PearsPanelUnifiedTitleAndToolbarMask;

    // The reference requires utility style for HUDs unless the mask already
    // contains either titled or closable style (bits 0 or 3).
    if ((mask & PearsPanelHUDWindowMask) &&
        !(mask & ((1UL << 0) | (1UL << 3)))) {
        mask |= PearsPanelUtilityWindowMask;
        NSWindowStyleMask unsupported = mask &
            PearsPanelHUDUnsupportedStyleMask;
        if (unsupported != 0)
            mask &= ~PearsPanelHUDUnsupportedStyleMask;
    }
    return mask;
}

- (void)resignKeyWindow
{
    // Tahoe finishes an active editing session for panels that are allowed to
    // become key only when needed, before NSWindow processes the resignation.
    // The compact local NSWindow does not yet implement this inherited hook;
    // keep subclass-provided implementations functional without sending an
    // unrecognized selector to the base class.
    if (self.becomesKeyOnlyIfNeeded) {
        SEL endEditingSelector = sel_registerName("endEditingFor:");
        if ([self respondsToSelector:endEditingSelector]) {
            ((void (*)(id, SEL, id))objc_msgSend)(self, endEditingSelector,
                                                  self);
        }
    }
    [super resignKeyWindow];
}

- (BOOL)isFloatingPanel
{
    return PearsPanelState(self, &PearsFloatingPanelKey);
}

- (void)setFloatingPanel:(BOOL)floatingPanel
{
    PearsSetPanelState(self, &PearsFloatingPanelKey, floatingPanel);
}

- (BOOL)becomesKeyOnlyIfNeeded
{
    return PearsPanelState(self, &PearsBecomesKeyOnlyIfNeededKey);
}

- (void)setBecomesKeyOnlyIfNeeded:(BOOL)becomesKeyOnlyIfNeeded
{
    PearsSetPanelState(self, &PearsBecomesKeyOnlyIfNeededKey,
                       becomesKeyOnlyIfNeeded);
}

- (BOOL)worksWhenModal
{
    return PearsPanelState(self, &PearsWorksWhenModalKey);
}

- (void)setWorksWhenModal:(BOOL)worksWhenModal
{
    PearsSetPanelState(self, &PearsWorksWhenModalKey, worksWhenModal);
}

@end
