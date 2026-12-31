// SPDX-License-Identifier: MIT
#import <AppKit/NSFont.h>
#import <AppKit/NSFontManager.h>
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <assert.h>

int main(void)
{
    NSFontManager *manager = [NSFontManager sharedFontManager];
    NSString *collection = @"NSFont batch fixture";
    NSDictionary *descriptor = @{ @"name": @"Helvetica" };
    assert([manager addCollection:collection options:0]);
    assert(![manager addCollection:collection options:0]);
    [manager addFontDescriptors:@[descriptor, descriptor] toCollection:collection];
    assert([manager fontDescriptorsInCollection:collection].count == 1);
    assert([[manager collectionNames] containsObject:collection]);
    [manager removeFontDescriptor:descriptor fromCollection:collection];
    assert([manager fontDescriptorsInCollection:collection].count == 0);
    [manager addFontDescriptors:@[descriptor] toCollection:collection];
    [manager saveFontCollection:collection withName:@"NSFont batch copy"];
    assert([manager fontDescriptorsInCollection:@"NSFont batch copy"].count == 1);
    assert([manager removeCollection:collection]);
    assert([manager removeCollection:@"NSFont batch copy"]);

    NSFont *font = [NSFont systemFontOfSize:14.0];
    assert(font != nil && font.fontDescriptor != nil);
    assert(font.underlineThickness >= 0.0);
    NSFontPanel *panel = [manager fontPanel:YES];
    [panel setPreviewFont:font];
    assert(panel.previewFont == font);
    [panel setPanelFont:font isMultiple:NO];
    assert(panel.panelFont == font && manager.selectedFont == font);
    return 0;
}
