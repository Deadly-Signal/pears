// SPDX-License-Identifier: MIT
#import <AppKit/NSPDFPanel.h>
#import <AppKit/NSPDFInfo.h>
#import <AppKit/NSViewController.h>
#import <Foundation/NSPathUtilities.h>
#import <objc/runtime.h>
#import <objc/message.h>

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
- (NSString *)defaultFileName { return _defaultFileName; }
- (void)setDefaultFileName:(NSString *)value { _defaultFileName = [value copy]; }
- (id)_panel { return _panel; }
- (void)_setPanel:(id)value { _panel = value; }
- (NSPDFInfo *)_printInfo { return _private; }
- (void)_setPrintInfo:(NSPDFInfo *)info { _private = info; }
- (BOOL)_okButtonDisabled {
    return _panel == nil || ![_panel respondsToSelector:@selector(URL)];
}
- (void)_setOKButtonDisabled:(BOOL)disabled {
    SEL selector = NSSelectorFromString(@"setEnabled:");
    id button = [_panel respondsToSelector:@selector(OKButton)]
        ? ((id (*)(id, SEL))objc_msgSend)(_panel, @selector(OKButton)) : nil;
    if ([button respondsToSelector:selector])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(button, selector, !disabled);
}
- (NSString *)defaultButtonTitle { return PearsPDFPanelTitles(self, NO).defaultTitle; }
- (void)setDefaultButtonTitle:(NSString *)value { PearsPDFPanelTitles(self, YES).defaultTitle = value; }
- (NSString *)cancelButtonTitle { return PearsPDFPanelTitles(self, NO).cancelTitle; }
- (void)setCancelButtonTitle:(NSString *)value { PearsPDFPanelTitles(self, YES).cancelTitle = value; }
- (void)beginSheetWithPDFInfo:(NSPDFInfo *)info modalForWindow:(id)window completionHandler:(void (^)(NSPDFInfo *))handler {
    [self _setPrintInfo:info];
    Class savePanelClass = NSClassFromString(@"NSSavePanel");
    SEL factory = NSSelectorFromString(@"savePanel");
    id panel = [savePanelClass respondsToSelector:factory]
        ? ((id (*)(id, SEL))objc_msgSend)(savePanelClass, factory) : nil;
    if (panel == nil) {
        // A host without NSSavePanel has no user-approved destination. Do not
        // synthesize a path or overwrite NSPDFInfo.URL in this fallback.
        if (handler != nil) handler(nil);
        return;
    }
    [self _setPanel:panel];
    NSString *name = _defaultFileName;
    if (name.length == 0 && [info.URL isKindOfClass:[NSURL class]])
        name = info.URL.lastPathComponent;
    if (name.length == 0) name = @"Untitled.pdf";
    if (![info isFileExtensionHidden] &&
        ![[[name pathExtension] lowercaseString] isEqualToString:@"pdf"])
        name = [name stringByAppendingPathExtension:@"pdf"];
    SEL nameSelector = NSSelectorFromString(@"setNameFieldStringValue:");
    if ([panel respondsToSelector:nameSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(panel, nameSelector, name);
    SEL accessorySelector = NSSelectorFromString(@"setAccessoryView:");
    id accessory = [_accessoryController respondsToSelector:@selector(view)]
        ? ((id (*)(id, SEL))objc_msgSend)(_accessoryController, @selector(view)) : nil;
    if (accessory != nil && [panel respondsToSelector:accessorySelector])
        ((void (*)(id, SEL, id))objc_msgSend)(panel, accessorySelector, accessory);
    SEL sheetSelector = NSSelectorFromString(@"beginSheetModalForWindow:completionHandler:");
    if (window != nil && [panel respondsToSelector:sheetSelector]) {
        ((void (*)(id, SEL, id, id))objc_msgSend)(panel, sheetSelector, window,
            ^(NSInteger response) {
                NSURL *URL = nil;
                if (response == 1 && [panel respondsToSelector:@selector(URL)]) {
                    id selectedURL =
                        ((id (*)(id, SEL))objc_msgSend)(panel, @selector(URL));
                    if ([selectedURL isKindOfClass:[NSURL class]] &&
                        [selectedURL isFileURL])
                        URL = selectedURL;
                }
                if (URL != nil) info.URL = URL;
                if (handler != nil) handler(URL != nil ? info : nil);
                [self _setPanel:nil];
                [self _setPrintInfo:nil];
            });
        return;
    }
    SEL runSelector = NSSelectorFromString(@"runModal");
    NSInteger response = [panel respondsToSelector:runSelector]
        ? ((NSInteger (*)(id, SEL))objc_msgSend)(panel, runSelector) : 0;
    id selectedURL = response == 1 && [panel respondsToSelector:@selector(URL)]
        ? ((id (*)(id, SEL))objc_msgSend)(panel, @selector(URL)) : nil;
    NSURL *URL = [selectedURL isKindOfClass:[NSURL class]] &&
        [selectedURL isFileURL] ? selectedURL : nil;
    if (URL != nil) info.URL = URL;
    if (handler != nil) handler(URL != nil ? info : nil);
    [self _setPanel:nil];
    [self _setPrintInfo:nil];
}
@end
