// SPDX-License-Identifier: MIT
#import <AppKit/NSFont.h>
#import <AppKit/NSFontManager.h>
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <assert.h>

int main(void)
{
    NSFontManager *manager = [NSFontManager sharedFontManager];
    NSFont *font = [NSFont fontWithName:@"Helvetica" size:13.0];
    assert(font != nil && font.fontDescriptor != nil);
    assert([manager availableFonts].count > 0);
    assert([manager availableFontFamilies].count > 0);
    assert([manager availableMembersOfFontFamily:font.familyName].count > 0);
    assert([manager fontNamed:font.fontName hasTraits:[manager traitsOfFont:font]]);
    assert([manager convertFont:font toSize:17.0].pointSize == 17.0);
    assert([manager convertWeight:YES ofFont:font] != nil);
    assert([manager fontNameWithFamily:font.familyName
                                traits:[manager traitsOfFont:font]
                                weight:[manager weightOfFont:font]] != nil);

    NSFontPanel *panel = [manager fontPanel:YES];
    assert(panel == [NSFontPanel sharedFontPanel]);
    [manager setSelectedFont:font isMultiple:NO];
    [panel setPanelFont:font isMultiple:NO];
    assert(panel.panelFont == font && manager.selectedFont == font);
    assert([manager convertFontTraits:[manager traitsOfFont:font]] ==
           [manager traitsOfFont:font]);
    return 0;
}
