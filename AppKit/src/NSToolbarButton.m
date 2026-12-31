// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarExtras.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsToolbarButtonItemKey;
static char PearsToolbarButtonFocusViewKey;
static char PearsToolbarButtonRolloverKey;

@implementation NSToolbarButton
// TODO: Match Tahoe focus-ring and cached-image drawing.
- (instancetype)initWithItem:(NSToolbarItem *)item {
    self = [super initWithFrame:NSZeroRect];
    if (self) {
        objc_setAssociatedObject(self, &PearsToolbarButtonItemKey, item, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        self.bezelStyle = NSBezelStyleToolbar;
        self.title = item.label.length ? item.label : (item.title ?: @"");
        self.image = item.image;
        self.target = item.target;
        self.action = item.action;
        self.toolTip = item.toolTip;
        self.enabled = item.isEnabled;
    }
    return self;
}
- (NSView *)focusRingView { return objc_getAssociatedObject(self, &PearsToolbarButtonFocusViewKey); }
- (void)setFocusRingView:(NSView *)view { objc_setAssociatedObject(self, &PearsToolbarButtonFocusViewKey, view, OBJC_ASSOCIATION_ASSIGN); }
- (BOOL)showingRollover { return [objc_getAssociatedObject(self, &PearsToolbarButtonRolloverKey) boolValue]; }
- (void)setShowingRollover:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsToolbarButtonRolloverKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSToolbarItem *item = objc_getAssociatedObject(self, &PearsToolbarButtonItemKey);
    if (item != nil) {
        self.title = value && _alternateTitle != nil ? _alternateTitle :
            (_primaryTitle ?: (item.label.length ? item.label : item.title ?: @""));
        self.toolTip = value && _alternateToolTip != nil ? _alternateToolTip :
            (_primaryToolTip ?: item.toolTip);
        self.action = value && _alternateAction != NULL ? _alternateAction :
            (_primaryAction != NULL ? _primaryAction : item.action);
    }
    [self setNeedsDisplay:YES];
}
- (void)setTitle:(NSString *)title { [super setTitle:title]; }
- (void)setImage:(NSImage *)image { [super setImage:image]; }
@end
