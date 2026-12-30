// SPDX-License-Identifier: MIT
#import <AppKit/NSFontPanel.h>
#import <assert.h>

int main(void)
{
    assert(![NSFontPanel sharedFontPanelExists]);
    NSFontPanel *panel = [NSFontPanel sharedFontPanel];
    assert(panel != nil);
    assert([NSFontPanel sharedFontPanelExists]);
    assert(panel == [NSFontPanel sharedFontPanel]);
    assert(panel.isEnabled);
    panel.enabled = NO;
    assert(!panel.isEnabled);
    panel.enabled = YES;
    assert(panel.isEnabled);
    assert([panel panelConvertFont:nil] == nil);
    [panel setPanelFont:nil isMultiple:YES];
    assert([panel panelConvertFont:nil] == nil);
    return 0;
}
