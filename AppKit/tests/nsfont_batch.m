// SPDX-License-Identifier: MIT
#import <AppKit/NSFont.h>
#import <AppKit/NSFontManager.h>
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSString.h>
#import <assert.h>

int main(void)
{
    NSFont *font = [NSFont systemFontOfSize:13.0];
    assert(font != nil && font.pointSize == 13.0);
    assert(font.fontName.length > 0 && font.familyName.length > 0);
    assert(font.fontDescriptor != nil && font.ascender > 0);
    assert([NSFont fontWithDescriptor:font.fontDescriptor size:18.0].pointSize == 18.0);

    NSFontManager *manager = [NSFontManager sharedFontManager];
    assert([manager convertFont:font toSize:18.0].pointSize == 18.0);
    assert([manager convertFont:font toHaveTrait:0] == font);
    assert([manager convertFont:font toNotHaveTrait:0] != nil);
    assert([manager convertFont:font] == font);

    NSFontPanel *panel = [NSFontPanel sharedFontPanel];
    [panel setPanelFont:font isMultiple:NO];
    assert(panel.panelFont == font && !panel.isMultiple);
    [panel setPreviewFont:font];
    assert(panel.previewFont == font);
    panel.enabled = NO;
    assert(!panel.isEnabled);
    panel.enabled = YES;
    return 0;
}
