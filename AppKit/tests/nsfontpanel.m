// SPDX-License-Identifier: MIT
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSObject.h>
#import <assert.h>

@interface NSFontPanelTestFont : NSObject
@end

@implementation NSFontPanelTestFont
@end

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
    assert(panel.panelFont == nil);
    assert(!panel.isMultiple);
    [panel setPanelFont:nil isMultiple:YES];
    assert(panel.panelFont == nil);
    assert(panel.isMultiple);
    assert([panel panelConvertFont:nil] == nil);

    NSFontPanelTestFont *font = [[NSFontPanelTestFont alloc] init];
    [panel setPanelFont:(NSFont *)font isMultiple:NO];
    assert(panel.panelFont == (NSFont *)font);
    assert(!panel.isMultiple);
    [panel setPanelFont:nil isMultiple:NO];
    assert(panel.panelFont == nil);
    return 0;
}
