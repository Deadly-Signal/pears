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

    panel.floatingPanel = NO;
    panel.becomesKeyOnlyIfNeeded = NO;
    panel.worksWhenModal = NO;
    if (panel.isFloatingPanel || panel.becomesKeyOnlyIfNeeded ||
        panel.worksWhenModal)
        return 3;

    PanelEditingProbe *editingPanel = [[PanelEditingProbe alloc]
        initWithContentRect:NSMakeRect(0, 0, 120, 80)
                  styleMask:0
                    backing:2
                      defer:NO];
    [editingPanel resignKeyWindow];
    if (editingPanel.endEditingCalls != 0)
        return 4;
    editingPanel.becomesKeyOnlyIfNeeded = YES;
    [editingPanel resignKeyWindow];
    if (editingPanel.endEditingCalls != 1 ||
        !editingPanel.receivedSelfAsEditingTarget)
        return 5;
    [editingPanel resignKeyWindow];
    return editingPanel.endEditingCalls == 2 ? 0 : 6;
}
