// SPDX-License-Identifier: MIT
#import <AppKit/NSPrintPanel.h>
#import <AppKit/NSPrintInfo.h>
#import <AppKit/NSViewController.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsPrintPanelExtraKey;
@interface PearsPrintPanelExtras : NSObject
@property (copy) NSString *title;
@property (copy) NSString *prompt;
@property (copy) NSString *helpLink;
@property (copy) NSString *name;
@end
@implementation PearsPrintPanelExtras
@end
static PearsPrintPanelExtras *PearsExtras(NSPrintPanel *panel, BOOL create) {
    PearsPrintPanelExtras *extras = objc_getAssociatedObject(panel, &PearsPrintPanelExtraKey);
    if (!extras && create) { extras = [[PearsPrintPanelExtras alloc] init]; objc_setAssociatedObject(panel, &PearsPrintPanelExtraKey, extras, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return extras;
}
@implementation NSPrintPanel
+ (instancetype)printPanel { return [[self alloc] init]; }
- (instancetype)init {
    self = [super init];
    if (self) _accessoryControllers = [[NSMutableArray alloc] init];
    return self;
}
- (NSArray *)accessoryControllers { return [_accessoryControllers copy]; }
- (NSUInteger)options { return (NSUInteger)_options; }
- (void)setOptions:(NSUInteger)value { _options = (NSInteger)value; }
- (NSString *)defaultButtonTitle { return _defaultButtonTitle; }
- (void)setDefaultButtonTitle:(NSString *)value { if (_defaultButtonTitle != value) { _defaultButtonTitle = [value copy]; } }
- (NSString *)helpAnchor { return _helpAnchor; }
- (void)setHelpAnchor:(NSString *)value { if (_helpAnchor != value) { _helpAnchor = [value copy]; } }
- (NSString *)jobStyleHint { return _jobStyleHint; }
- (void)setJobStyleHint:(NSString *)value { if (_jobStyleHint != value) { _jobStyleHint = [value copy]; } }
- (NSString *)title { return PearsExtras(self, NO).title; }
- (void)setTitle:(NSString *)value { PearsExtras(self, YES).title = value; }
- (NSString *)prompt { return PearsExtras(self, NO).prompt; }
- (void)setPrompt:(NSString *)value { PearsExtras(self, YES).prompt = value; }
- (NSString *)helpLink { return PearsExtras(self, NO).helpLink; }
- (void)setHelpLink:(NSString *)value { PearsExtras(self, YES).helpLink = value; }
- (NSString *)name { return PearsExtras(self, NO).name; }
- (void)setName:(NSString *)value { PearsExtras(self, YES).name = value; }
- (NSPrintInfo *)printInfo { return _presentedPrintInfo ?: _originalPrintInfo; }
- (void)addAccessoryController:(NSViewController *)controller { if (controller && ![_accessoryControllers containsObject:controller]) [_accessoryControllers addObject:controller]; }
- (void)removeAccessoryController:(NSViewController *)controller { if (controller) [_accessoryControllers removeObject:controller]; }
- (void)reload {
    // TODO: Refresh accessory and printer data once a print backend is connected.
}
- (NSInteger)runModalWithPrintInfo:(NSPrintInfo *)info {
    if (_presentedPrintInfo != info) { _presentedPrintInfo = info; }
    // A missing print backend fails closed as a cancelled operation.
    return 0;
}
- (void)beginSheetWithPrintInfo:(NSPrintInfo *)info modalForWindow:(id)window delegate:(id)delegate didEndSelector:(SEL)selector contextInfo:(void *)contextInfo {
    (void)window;
    if (_presentedPrintInfo != info) { _presentedPrintInfo = info; }
    if (delegate && selector) ((void (*)(id, SEL, id, NSInteger, void *))objc_msgSend)(delegate, selector, self, 0, contextInfo);
}
@end
