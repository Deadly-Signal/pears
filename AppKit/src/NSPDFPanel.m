// SPDX-License-Identifier: MIT
#import <AppKit/NSPDFPanel.h>
#import <AppKit/NSPDFInfo.h>
#import <objc/runtime.h>

static char PearsPDFPanelButtonTitlesKey;
@interface PearsPDFPanelButtonTitles : NSObject
@property (copy) NSString *defaultTitle;
@property (copy) NSString *cancelTitle;
@end
@implementation PearsPDFPanelButtonTitles
@end
static PearsPDFPanelButtonTitles *PearsPDFPanelTitles(NSPDFPanel *panel, BOOL create) {
    PearsPDFPanelButtonTitles *titles = objc_getAssociatedObject(panel, &PearsPDFPanelButtonTitlesKey);
    if (!titles && create) {
        titles = [[PearsPDFPanelButtonTitles alloc] init];
        objc_setAssociatedObject(panel, &PearsPDFPanelButtonTitlesKey, titles, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return titles;
}

@implementation NSPDFPanel
+ (instancetype)panel { return [[self alloc] init]; }
- (NSViewController *)accessoryController { return _accessoryController; }
- (void)setAccessoryController:(NSViewController *)value { if (_accessoryController != value) { _accessoryController = value; } }
- (NSInteger)options { return _options; }
- (void)setOptions:(NSInteger)value { _options = value; }
- (NSString *)defaultButtonTitle { return PearsPDFPanelTitles(self, NO).defaultTitle; }
- (void)setDefaultButtonTitle:(NSString *)value { PearsPDFPanelTitles(self, YES).defaultTitle = value; }
- (NSString *)cancelButtonTitle { return PearsPDFPanelTitles(self, NO).cancelTitle; }
- (void)setCancelButtonTitle:(NSString *)value { PearsPDFPanelTitles(self, YES).cancelTitle = value; }
- (void)beginSheetWithPDFInfo:(NSPDFInfo *)info modalForWindow:(id)window completionHandler:(void (^)(NSPDFInfo *))handler {
    // TODO: Connect a native PDF save panel when a supported save-panel backend exists.
    (void)window; if (handler) handler(info);
}
@end
