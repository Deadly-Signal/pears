// SPDX-License-Identifier: MIT
#import <AppKit/NSCloudSharingPanel.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSURL.h>
#import <objc/runtime.h>

static char PearsCloudSharingAccessoryKey, PearsCloudSharingPreviewKey;

@implementation NSCloudSharingPanel
+ (instancetype)panel
{
    return [[self alloc] init];
}

- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (NSString *)helpAnchor { return _helpAnchor; }
- (void)setHelpAnchor:(NSString *)value { _helpAnchor = [value copy]; }
- (NSString *)primaryMessageTemplate { return _messageTemplate1; }
- (void)setPrimaryMessageTemplate:(NSString *)value { _messageTemplate1 = [value copy]; }
- (NSString *)primaryMessageTemplateForSharedDocument { return _messageTemplate2; }
- (void)setPrimaryMessageTemplateForSharedDocument:(NSString *)value { _messageTemplate2 = [value copy]; }
- (NSString *)secondaryMessage { return _message3; }
- (void)setSecondaryMessage:(NSString *)value { _message3 = [value copy]; }
- (NSString *)secondaryMessageForSharedDocument { return _message4; }
- (void)setSecondaryMessageForSharedDocument:(NSString *)value { _message4 = [value copy]; }
- (NSString *)shareButtonLabel { return _shareButtonLabel; }
- (void)setShareButtonLabel:(NSString *)value { _shareButtonLabel = [value copy]; }
- (signed char)documentHasPassword { return _documentHasPassword; }
- (void)setDocumentHasPassword:(signed char)value { _documentHasPassword = value; }
- (NSArray *)servicesToCustomize { return _servicesToCustomize; }
- (void)setServicesToCustomize:(NSArray *)value { _servicesToCustomize = [value copy]; }
- (NSURL *)ubiquitousDocumentURL { return _ubiquitousDocumentURL; }
- (void)setUbiquitousDocumentURL:(NSURL *)value { _ubiquitousDocumentURL = [value copy]; }
- (NSImage *)thumbnailImage { return _thumbnailImage; }
- (void)setThumbnailImage:(NSImage *)value { _thumbnailImage = value; }
- (NSViewController *)shareAccessoryViewController
{
    return objc_getAssociatedObject(self, &PearsCloudSharingAccessoryKey);
}
- (void)setShareAccessoryViewController:(NSViewController *)value
{
    objc_setAssociatedObject(self, &PearsCloudSharingAccessoryKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (BOOL)showsPreview
{
    return [objc_getAssociatedObject(self, &PearsCloudSharingPreviewKey) boolValue];
}
- (void)setShowsPreview:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsCloudSharingPreviewKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)beginSheetModalForWindow:(NSWindow *)window completionHandler:(void (^)(long long))handler
{
    (void)window;
    // TODO: Replace the deterministic cancellation result with CloudKit sheet
    // presentation once its service contract and result-code mapping exist.
    if (handler != nil)
        handler(0);
}
- (void)beginSheetWithCompletionHandler:(void (^)(long long))handler
{
    [self beginSheetModalForWindow:nil completionHandler:handler];
}
@end
