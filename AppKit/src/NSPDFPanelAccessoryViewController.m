// SPDX-License-Identifier: MIT
#import <AppKit/NSPDFPanelAccessoryViewController.h>
#import <objc/runtime.h>

@interface PearsPDFAccessoryExtras : NSObject
@property (copy) NSString *defaultButtonTitle;
@end
@implementation PearsPDFAccessoryExtras
@end
static char PearsPDFAccessoryExtraKey;
@implementation NSPDFPanelAccessoryViewController
// The title is implementation-only state; the Tahoe superclass layout stays unchanged.
- (NSString *)defaultButtonTitle { return [objc_getAssociatedObject(self, &PearsPDFAccessoryExtraKey) defaultButtonTitle]; }
- (void)setDefaultButtonTitle:(NSString *)value {
    PearsPDFAccessoryExtras *extras = objc_getAssociatedObject(self, &PearsPDFAccessoryExtraKey);
    if (!extras) { extras = [[PearsPDFAccessoryExtras alloc] init]; objc_setAssociatedObject(self, &PearsPDFAccessoryExtraKey, extras, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    extras.defaultButtonTitle = value;
}
@end
