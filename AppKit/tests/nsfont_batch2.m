// SPDX-License-Identifier: MIT
#import <AppKit/NSFont.h>
#import <AppKit/NSFontManager.h>
#import <AppKit/NSFontPanel.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <assert.h>

@interface NSFontBatch2Sender : NSObject
@property (nonatomic) NSInteger tag;
@end

@implementation NSFontBatch2Sender
@end

@interface NSFontBatch2Target : NSObject
@property (nonatomic) NSUInteger actions;
- (void)fontChanged:(id)sender;
@end

@implementation NSFontBatch2Target
- (void)fontChanged:(id)sender
{
    assert(sender != nil);
    self.actions++;
}
@end

int main(void)
{
    NSFontManager *manager = [NSFontManager sharedFontManager];
    NSFont *font = [NSFont fontWithName:@"Helvetica" size:13.0];
    assert(font != nil);
    assert(font.familyName.length > 0);
    assert(font.fontDescriptor != nil);
    assert(font.ascender > 0.0);
    assert(font.capHeight > 0.0);
    assert(font.xHeight > 0.0);

    NSArray *members = [manager availableMembersOfFontFamily:font.familyName];
    assert(members.count > 0);
    assert([members containsObject:font.fontName]);
    assert([manager availableFontNamesMatchingFontDescriptor:font.fontDescriptor].count > 0);
    assert([manager convertFont:font toFamily:font.familyName] != nil);
    assert([manager convertFont:font toFace:@"Regular"] != nil);

    NSFontPanel *panel = [manager fontPanel:YES];
    [panel setPanelFont:font isMultiple:NO];
    assert(panel.previewFont == font);
    NSFont *larger = [manager convertFont:font toSize:19.0];
    [panel setPreviewFont:larger];
    assert(panel.previewFont == larger);
    [panel setPanelFont:font isMultiple:NO];
    assert(panel.previewFont == font);

    NSFontBatch2Target *target = [[NSFontBatch2Target alloc] init];
    manager.target = target;
    manager.action = @selector(fontChanged:);
    [manager setSelectedFont:font isMultiple:NO];
    NSFont *originalSelection = manager.selectedFont;
    [manager addFontTrait:1ULL];
    assert(target.actions == 1);
    assert(manager.selectedFont == originalSelection);
    assert(manager.currentFontAction == 0);
    manager.enabled = NO;
    [manager removeFontTrait:1ULL];
    assert(target.actions == 1);
    manager.enabled = YES;

    NSFontBatch2Sender *sender = [[NSFontBatch2Sender alloc] init];
    sender.tag = 15;
    [manager modifyFont:sender];
    assert(manager.selectedFont == originalSelection);
    assert(target.actions == 2);
    return 0;
}
