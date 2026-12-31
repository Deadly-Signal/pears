// SPDX-License-Identifier: MIT
#import <AppKit/PearsInspectorBarItemController.h>

@implementation __NSInspectorBarItemController
@synthesize fullyJustified = _fullyJustified;
@synthesize inspectorState = _inspectorState;
@synthesize stylePopup;
@synthesize fontFamilyPopup;
@synthesize fontFacePopup;
@synthesize fontSizeComboBox;
@synthesize foregroundColorWell;
@synthesize backgroundColorWell;
@synthesize textStyleSwitches;
@synthesize alignmentSwitches;
@synthesize horizontalAlignmentContainer;
@synthesize horizontalAlignmentLCRSwitches;
@synthesize horizontalAlignmentJSwitches;
@synthesize lineSpacingPopup;
@synthesize listPopup;

- (instancetype)initWithInspectorBar:(NSInspectorBar *)bar
{
    self = [super init];
    if (self != nil)
        _inspectorBar = bar;
    return self;
}
- (id)client { return _client ?: _inspectorBar.client; }
- (BOOL)inspectorBarItemCanBeDetached:(id)item { (void)item; return NO; }
- (BOOL)inspectorBarItemDetachesFirst:(id)item { (void)item; return NO; }
- (void)menuNeedsUpdate:(NSMenu *)menu
{
    // TODO: Populate menus from NSTextView's private inspector-item model;
    // generic NSMenu contents cannot safely infer the active inspector section.
    (void)menu;
}
- (void)supportedInspectorItemViewsDidLoad { _flags._interfaceLoaded = 1; }
- (void)updateSelectedAttributes
{
    if ([self.client respondsToSelector:@selector(selectedRange)])
        _flags._multipleRanges = 0;
}
- (id)viewForInspectorBarItem:(id)item
{
    if ([item respondsToSelector:@selector(view)])
        return [item view];
    return nil;
}
@end
