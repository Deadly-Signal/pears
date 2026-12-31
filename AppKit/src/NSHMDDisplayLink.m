// SPDX-License-Identifier: MIT
#import <AppKit/NSHMDDisplayLink.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsHMDLinkValidKey;
static char PearsHMDLinkConcurrentKey;

@implementation NSHMDDisplayLink
+ (double)currentTimestamp { return NSDate.timeIntervalSinceReferenceDate; }
- (signed char)isValid { return [objc_getAssociatedObject(self, &PearsHMDLinkValidKey) boolValue]; }
- (signed char)valid { return self.isValid; }
- (void)invalidate { objc_setAssociatedObject(self, &PearsHMDLinkValidKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (void)resume {
    if (objc_getAssociatedObject(self, &PearsHMDLinkValidKey) == nil)
        objc_setAssociatedObject(self, &PearsHMDLinkValidKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)suspend { /* TODO: Connect suspension to the private display scheduler when available. */ }
- (signed char)executesConcurrently { return [objc_getAssociatedObject(self, &PearsHMDLinkConcurrentKey) boolValue]; }
- (void)setExecutesConcurrently:(signed char)value {
    objc_setAssociatedObject(self, &PearsHMDLinkConcurrentKey, @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
@end
