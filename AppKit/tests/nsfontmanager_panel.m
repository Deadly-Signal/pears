// SPDX-License-Identifier: MIT
#import <AppKit/NSFontManager.h>
#import <AppKit/NSFontPanel.h>
#import <AppKit/NSFont.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <assert.h>

@interface NSFontManagerPanelTarget : NSObject
@property NSUInteger calls;
- (void)changed:(id)sender;
@end
@implementation NSFontManagerPanelTarget
- (void)changed:(id)sender { (void)sender; self.calls++; }
@end

int main(void)
{
    NSFontManager *manager = [NSFontManager sharedFontManager];
    assert(manager == [NSFontManager sharedFontManager]);
    assert(manager.availableFonts != nil);
    assert(manager.availableFontFamilies != nil);
    assert([manager availableMembersOfFontFamily:@"not-a-real-family"].count == 0);
    assert([manager availableFontNamesWithTraits:0].count == manager.availableFonts.count);

    NSFont *font = [NSFont fontWithName:@"Helvetica" size:12.0];
    if (font != nil) {
        assert([manager convertFont:font toSize:16.0].pointSize == 16.0);
        assert([manager convertFont:font toFamily:@"Helvetica"] != nil);
        assert([manager convertFont:font toNotHaveTrait:0] != nil);
        assert([manager convertFont:font toApproximateTraits:0] != nil);
    }

    NSFontPanel *panel = [NSFontPanel sharedFontPanel];
    assert(panel == [NSFontPanel sharedFontPanel]);
    NSFontManagerPanelTarget *target = [NSFontManagerPanelTarget new];
    manager.target = target;
    manager.action = @selector(changed:);
    assert([manager sendAction]);
    assert(target.calls == 1);
    manager.enabled = NO;
    assert(![manager sendAction]);
    manager.enabled = YES;
    panel.enabled = NO;
    assert(!panel.isEnabled);
    panel.enabled = YES;
    [panel setPanelFont:font isMultiple:NO];
    assert(manager.selectedFont == font);
    assert(!manager.isMultiple);
    panel.target = nil;
    panel.action = NULL;
    [panel setPanelFont:[NSFont systemFontOfSize:13.0] isMultiple:NO];
    assert(target.calls == 2);
    return 0;
}
