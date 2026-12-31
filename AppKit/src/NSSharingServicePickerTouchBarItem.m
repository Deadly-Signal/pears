// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSSharingServicePicker.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PBSharingItems, PBSharingDelegate, PBSharingTitle, PBSharingImage, PBSharingEnabled;
static char PBSharingPicker;
@implementation NSSharingServicePickerTouchBarItem
- (void)_showSharingPicker:(id)sender
{
    NSView *view = [sender isKindOfClass:[NSView class]] ? sender : self.view;
    NSSharingServicePicker *picker =
        [[NSSharingServicePicker alloc] initWithItems:self.items];
    objc_setAssociatedObject(self, &PBSharingPicker, picker,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [picker showRelativeToRect:NSZeroRect ofView:view preferredEdge:0];
}
- (NSArray *)items { id d = self.delegate; return [d respondsToSelector:@selector(itemsForSharingServicePickerTouchBarItem:)] ? [d itemsForSharingServicePickerTouchBarItem:self] : (objc_getAssociatedObject(self, &PBSharingItems) ?: @[]); }
- (NSArray *)sharingItems { return self.items; }
- (void)setSharingItems:(NSArray *)v { objc_setAssociatedObject(self, &PBSharingItems, [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)delegate { return objc_getAssociatedObject(self, &PBSharingDelegate); }
- (void)setDelegate:(id)v { objc_setAssociatedObject(self, &PBSharingDelegate, v, OBJC_ASSOCIATION_ASSIGN); }
- (NSString *)customizationLabel { return objc_getAssociatedObject(self, @selector(customizationLabel)) ?: self.identifier; }
- (void)setCustomizationLabel:(NSString *)v { objc_setAssociatedObject(self, @selector(customizationLabel), [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSString *)buttonTitle { return objc_getAssociatedObject(self, &PBSharingTitle); }
- (void)setButtonTitle:(NSString *)v { objc_setAssociatedObject(self, &PBSharingTitle, [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSImage *)buttonImage { return objc_getAssociatedObject(self, &PBSharingImage); }
- (void)setButtonImage:(NSImage *)v { objc_setAssociatedObject(self, &PBSharingImage, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)isEnabled { id v = objc_getAssociatedObject(self, &PBSharingEnabled); return v == nil || [v boolValue]; }
- (void)setEnabled:(BOOL)v { objc_setAssociatedObject(self, &PBSharingEnabled, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSView *)view {
    NSButton *b = [[NSButton alloc] initWithFrame:NSZeroRect];
    b.title = self.buttonTitle ?: @"Share";
    b.image = self.buttonImage;
    b.enabled = self.enabled;
    b.target = self;
    b.action = @selector(_showSharingPicker:);
    return b;
}
@end
