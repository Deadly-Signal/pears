// SPDX-License-Identifier: MIT
// Cross-link the Tahoe NSPanel selected state API.
#import <AppKit/NSPanel.h>

@interface PanelEditingProbe : NSPanel
@property (nonatomic) NSUInteger endEditingCalls;
@property (nonatomic) BOOL receivedSelfAsEditingTarget;
- (void)endEditingFor:(id)sender;
@end

@implementation PanelEditingProbe
- (void)endEditingFor:(id)sender
{
    self.endEditingCalls++;
    self.receivedSelfAsEditingTarget = sender == self;
}
@end

int main(void)
{
    if ([NSPanel performKeyEquivalent:nil])
        return 17;

    NSPanel *defaultPanel = [[NSPanel alloc] init];
    if (defaultPanel == nil ||
        defaultPanel.frame.origin.x != 100.0 ||
        defaultPanel.frame.origin.y != 100.0 ||
        defaultPanel.frame.size.width != 100.0 ||
        defaultPanel.frame.size.height != 100.0 ||
        defaultPanel.styleMask != NSWindowStyleMaskTitled)
        return 18;

    NSPanel *panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 240, 120)
                                                styleMask:0
                                                  backing:2
                                                    defer:NO];
    if (panel == nil)
        return 1;

    panel.floatingPanel = YES;
    panel.becomesKeyOnlyIfNeeded = YES;
    panel.worksWhenModal = YES;
    if (!panel.isFloatingPanel || !panel.becomesKeyOnlyIfNeeded ||
        !panel.worksWhenModal)
        return 2;
    NSPanel *utilityPanel = [[NSPanel alloc]
        initWithContentRect:NSMakeRect(0, 0, 100, 60)
                  styleMask:(1UL << 4)
                    backing:2
                      defer:NO];
    if (utilityPanel == nil)
        return 14;
    utilityPanel.floatingPanel = YES;
    if (!utilityPanel.isFloatingPanel || utilityPanel.worksWhenModal)
        return 15;
    utilityPanel.floatingPanel = NO;
    if (utilityPanel.isFloatingPanel || utilityPanel.worksWhenModal)
        return 16;
    utilityPanel.worksWhenModal = YES;
    utilityPanel.floatingPanel = YES;
    utilityPanel.floatingPanel = NO;
    if (utilityPanel.isFloatingPanel || !utilityPanel.worksWhenModal)
        return 19;

    panel.floatingPanel = NO;
    panel.becomesKeyOnlyIfNeeded = NO;
    panel.worksWhenModal = NO;
    if (panel.isFloatingPanel || panel.becomesKeyOnlyIfNeeded ||
        panel.worksWhenModal)
        return 3;
    panel.floatingPanel = YES;
    panel.worksWhenModal = YES;
    if (!panel.isFloatingPanel || !panel.worksWhenModal)
        return 12;
    panel.floatingPanel = NO;
    panel.worksWhenModal = NO;
    if (panel.isFloatingPanel || panel.worksWhenModal)
        return 13;
    NSWindowStyleMask validated =
        [NSPanel _validateStyleMask:(1UL << 4) | (1UL << 12)];
    if (validated != (1UL << 4))
        return 4;
    validated = [NSPanel _validateStyleMask:1UL << 13];
    if (!(validated & (1UL << 4)) || (validated & ((1UL << 6) |
                                                   (1UL << 12))))
        return 5;
    validated = [NSPanel _validateStyleMask:(1UL << 4) | (1UL << 12) |
                                           (1UL << 1)];
    if (validated != ((1UL << 4) | (1UL << 1)))
        return 9;
    // HUD key/closable variants do not take the utility/HUD correction path.
    validated = [NSPanel _validateStyleMask:(1UL << 13) | (1UL << 0) |
                                           (1UL << 6)];
    if (validated != ((1UL << 13) | (1UL << 0) | (1UL << 6)))
        return 10;
    // A non-key HUD filters all three unsupported bits, not unrelated bits.
    validated = [NSPanel _validateStyleMask:(1UL << 13) | (1UL << 4) |
                                           (1UL << 6) | (1UL << 12) |
                                           (1UL << 2)];
    if (validated != ((1UL << 13) | (1UL << 4) | (1UL << 2)))
        return 11;

    PanelEditingProbe *editingPanel = [[PanelEditingProbe alloc]
        initWithContentRect:NSMakeRect(0, 0, 120, 80)
                  styleMask:0
                    backing:2
                      defer:NO];
    [editingPanel resignKeyWindow];
    if (editingPanel.endEditingCalls != 0)
        return 6;
    editingPanel.becomesKeyOnlyIfNeeded = YES;
    [editingPanel resignKeyWindow];
    if (editingPanel.endEditingCalls != 1 ||
        !editingPanel.receivedSelfAsEditingTarget)
        return 7;
    [editingPanel resignKeyWindow];
    return editingPanel.endEditingCalls == 2 ? 0 : 8;
}
