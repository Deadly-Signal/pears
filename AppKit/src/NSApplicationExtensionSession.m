// SPDX-License-Identifier: MIT
#import <AppKit/NSApplicationExtensionSession.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsExtensionSessionInputItemsKey;
static char PearsExtensionSessionExtensionTypeKey;
static char PearsExtensionSessionCompletedKey;
static char PearsExtensionSessionResultItemsKey;
static char PearsExtensionSessionResultErrorKey;

@implementation NSApplicationExtensionSession
- (NSString *)extensionType {
    return objc_getAssociatedObject(self, &PearsExtensionSessionExtensionTypeKey);
}
- (NSProgress *)progress { return objc_getAssociatedObject(self, @selector(progress)); }
- (void)setProgress:(NSProgress *)value {
    objc_setAssociatedObject(self, @selector(progress), value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSArray *)inputItems {
    NSArray *items = objc_getAssociatedObject(self, &PearsExtensionSessionInputItemsKey);
    return items ?: @[];
}
- (void)completeSessionReturningItems:(NSArray *)items error:(NSError *)error {
    @synchronized (self) {
        if ([objc_getAssociatedObject(self, &PearsExtensionSessionCompletedKey) boolValue])
            return;
        objc_setAssociatedObject(self, &PearsExtensionSessionResultItemsKey,
                                 items ? [items copy] : @[], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsExtensionSessionResultErrorKey, error,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsExtensionSessionCompletedKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // TODO: Deliver the stored result through the extension-host IPC endpoint.
}
@end
