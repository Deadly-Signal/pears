// SPDX-License-Identifier: MIT
#import <AppKit/NSCloudKitShareProvider.h>
#import <Foundation/NSArray.h>
#import <objc/runtime.h>

typedef void (^PearsCloudPreparationHandler)(CKShare *, CKContainer *, NSError *);
typedef void (^PearsCloudPreparationBlock)(PearsCloudPreparationHandler);
static char PearsCloudShareKey, PearsCloudContainerKey, PearsCloudPreparationKey;

@implementation NSCloudKitShareProvider
- (instancetype)initWithShare:(id)share container:(id)container
{
    self = [super init];
    if (self != nil) {
        objc_setAssociatedObject(self, &PearsCloudShareKey, share, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsCloudContainerKey, container, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (instancetype)initWithPreparationHandler:(void (^)(void (^)(CKShare *, CKContainer *, NSError *)))handler
{
    self = [super init];
    if (self != nil)
        objc_setAssociatedObject(self, &PearsCloudPreparationKey, [handler copy],
                                 OBJC_ASSOCIATION_COPY_NONATOMIC);
    return self;
}
- (CKShare *)share { return objc_getAssociatedObject(self, &PearsCloudShareKey); }
- (CKContainer *)container { return objc_getAssociatedObject(self, &PearsCloudContainerKey); }
- (void)prepareShareWithCompletionHandler:(PearsCloudPreparationHandler)handler
{
    PearsCloudPreparationBlock preparation =
        objc_getAssociatedObject(self, &PearsCloudPreparationKey);
    if (preparation != nil) {
        preparation(^(CKShare *share, CKContainer *container, NSError *error) {
            if (handler != nil)
                handler(share, container, error);
        });
    } else if (handler != nil) {
        handler(self.share, self.container, nil);
    }
}
@end
