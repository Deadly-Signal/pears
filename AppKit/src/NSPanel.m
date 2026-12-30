// SPDX-License-Identifier: MIT
#import <AppKit/NSPanel.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

// NSPanel's behavior must preserve Tahoe's zero-ivar layout.
static char PearsBecomesKeyOnlyIfNeededKey;
static char PearsFloatingPanelKey;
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
    objc_setAssociatedObject(panel, key, @(enabled),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSPanel

- (instancetype)init
{
    // Tahoe creates a 100x100 titled, buffered window for the convenience
    // initializer instead of requiring callers to supply panel geometry.
    return [self initWithContentRect:NSMakeRect(100.0, 100.0, 100.0, 100.0)
                           styleMask:NSWindowStyleMaskTitled
                             backing:NSBackingStoreBuffered
                               defer:NO];
}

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

+ (BOOL)performKeyEquivalent:(NSEvent *)event
{
    // Tahoe warns that key-equivalent dispatch to NSPanel is unsupported and
    // does not consume the event. Keep the argument intentionally unused.
    (void)event;
    return NO;
}

- (void)resignKeyWindow
{
    // Tahoe finishes an active editing session for panels that are allowed to
    // become key only when needed, before NSWindow processes the resignation.
    if (self.becomesKeyOnlyIfNeeded)
        [self endEditingFor:self];
    [super resignKeyWindow];
}

- (BOOL)isFloatingPanel
{
    return PearsPanelState(self, &PearsFloatingPanelKey);
}

- (void)setFloatingPanel:(BOOL)floatingPanel
{
    // Mirror the superclass flag in associated storage: NSWindow's private
    // flag layout is intentionally not part of this clean-room ABI.
    PearsSetPanelState(self, &PearsFloatingPanelKey, floatingPanel);

    // Tahoe first propagates the requested state through the modal-policy
    // setter, then writes the effective value after applying style policy.
    [self setWorksWhenModal:floatingPanel];
    BOOL effectiveFloatingPanel =
        floatingPanel && (self.styleMask & PearsPanelUtilityWindowMask) != 0;
    [self setWorksWhenModal:effectiveFloatingPanel];
    PearsSetPanelState(self, &PearsFloatingPanelKey,
                       effectiveFloatingPanel);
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
