// SPDX-License-Identifier: MIT
#import <AppKit/NSFontPanel.h>
#import <AppKit/NSFontManager.h>
#import <Foundation/NSObject.h>
#import <assert.h>

@interface NSFontPanelTestFont : NSObject
@property (nonatomic, copy) NSString *familyName;
@property (nonatomic, copy) NSString *fontName;
@property (nonatomic) CGFloat pointSize;
@end

@implementation NSFontPanelTestFont
@end

@interface NSFontPanelTestTarget : NSObject
@property (nonatomic) NSUInteger actionCount;
- (void)fontPanelChanged:(id)sender;
@end

@implementation NSFontPanelTestTarget
- (void)fontPanelChanged:(id)sender
{
    assert([sender isKindOfClass:[NSFontPanel class]]);
    self.actionCount++;
}
@end

int main(void)
{
    assert(![NSFontPanel sharedFontPanelExists]);
    NSFontPanel *panel = [NSFontPanel sharedFontPanel];
    assert(panel != nil);
    assert([NSFontPanel sharedFontPanelExists]);
    assert(panel == [NSFontPanel sharedFontPanel]);
    assert(panel.isEnabled);
    assert(!panel.worksWhenModal);
    panel.worksWhenModal = YES;
    assert(panel.worksWhenModal);
    panel.worksWhenModal = NO;
    assert(!panel.worksWhenModal);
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
    [panel setPanelFont:nil isMultiple:YES];
    assert(panel.isMultiple);
    assert([panel panelConvertFont:nil] == nil);

    NSFontPanelTestFont *font = [[NSFontPanelTestFont alloc] init];
    NSFontPanelTestTarget *target = [[NSFontPanelTestTarget alloc] init];
    panel.target = target;
    panel.action = @selector(fontPanelChanged:);
    [panel setPanelFont:(NSFont *)font isMultiple:NO];
    assert(panel.panelFont == (NSFont *)font);
    assert(!panel.isMultiple);
    assert(target.actionCount == 1);
    NSFontManager *manager = [NSFontManager sharedFontManager];
    assert(manager.selectedFont == (NSFont *)font);
    assert(!manager.isMultiple);
    [panel setPanelFont:(NSFont *)font isMultiple:NO];
    assert(target.actionCount == 1);
    [panel setPanelFont:(NSFont *)font isMultiple:YES];
    assert(target.actionCount == 2);
    assert(manager.selectedFont == (NSFont *)font);
    assert(manager.isMultiple);
    NSFontPanelTestFont *equivalentFont = [[NSFontPanelTestFont alloc] init];
    equivalentFont.familyName = font.familyName;
    equivalentFont.fontName = font.fontName;
    equivalentFont.pointSize = font.pointSize;
    [panel setPanelFont:(NSFont *)equivalentFont isMultiple:YES];
    assert(panel.panelFont == (NSFont *)equivalentFont);
    assert(target.actionCount == 2);
    equivalentFont.pointSize = 13.0;
    [panel setPanelFont:(NSFont *)equivalentFont isMultiple:YES];
    assert(target.actionCount == 3);
    equivalentFont.pointSize = font.pointSize;
    [panel setPanelFont:(NSFont *)equivalentFont isMultiple:NO];
    assert(target.actionCount == 4);
    assert(!panel.isMultiple);
    [panel setPanelFont:(NSFont *)font isMultiple:NO];
    assert(target.actionCount == 4);
    panel.target = nil;
    [panel setPanelFont:nil isMultiple:NO];
    assert(panel.panelFont == nil);
    assert(target.actionCount == 4);
    assert(manager.selectedFont == nil);
    assert(!manager.isMultiple);
    return 0;
}
