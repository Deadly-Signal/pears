// SPDX-License-Identifier: MIT
#import <AppKit/NSFont.h>
#import <AppKit/NSFontManager.h>
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <assert.h>

@interface NSFontPanelBatchTarget : NSObject
@property NSUInteger calls;
- (void)changed:(id)sender;
@end

@implementation NSFontPanelBatchTarget
- (void)changed:(id)sender { (void)sender; self.calls++; }
@end

int main(void)
{
    NSFontManager *manager = [NSFontManager sharedFontManager];
    NSFontPanel *panel = [manager fontPanel:YES];
    NSFontPanelBatchTarget *target = [NSFontPanelBatchTarget new];
    NSDictionary *descriptor = @{ @"name": @"Helvetica", @"size": @12 };
    NSString *name = @"NSFont panel batch collection";

    assert([manager addCollection:name options:0]);
    [manager addFontDescriptors:@[descriptor, descriptor] toCollection:name];
    assert([manager fontDescriptorsInCollection:name].count == 1);
    assert([manager fontDescriptorsInCollection:name.uppercaseString].count == 1);
    [manager saveFontCollection:name withName:@"NSFont panel batch copy"];
    assert([manager fontDescriptorsInCollection:@"NSFont panel batch copy"].count == 1);

    panel.target = target;
    panel.action = @selector(changed:);
    NSFont *font = [NSFont systemFontOfSize:14];
    [panel setPreviewFont:font];
    assert(panel.previewFont == font);
    [panel setPanelFont:font isMultiple:NO];
    assert(panel.panelFont == font && manager.selectedFont == font);
    assert(target.calls == 1);
    [panel setPanelFont:font isMultiple:NO];
    assert(target.calls == 1);
    [panel setPanelFont:font isMultiple:YES];
    assert(panel.isMultiple && manager.isMultiple && target.calls == 2);

    assert([manager removeCollection:name]);
    assert([manager removeCollection:@"NSFont panel batch copy"]);
    return 0;
}
