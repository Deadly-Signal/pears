// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarFinder.h>
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char NSTouchBarFinderInvalidatedKey;
@implementation NSTouchBarFinder
- (instancetype)initWithRootProviderContainer:(id)container observer:(id)observer {
    if ((self = [super init])) {
        _rootProviderContainer = container;
        _observer = observer;
        _observationsByProvider = [[NSMapTable alloc] init];
        id provider = container;
        while (provider != nil) {
            id bar = [provider respondsToSelector:@selector(touchBar)] ? [provider touchBar] : nil;
            if (bar != nil) {
                if ([observer respondsToSelector:@selector(touchBarFinderDidFindTouchBar:)])
                    [observer touchBarFinderDidFindTouchBar:bar];
                break;
            }
            provider = [provider respondsToSelector:@selector(parentTouchBarProvider)] ?
                [provider parentTouchBarProvider] : nil;
        }
    }
    return self;
}
- (void)invalidate {
    objc_setAssociatedObject(self, &NSTouchBarFinderInvalidatedKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [_observationsByProvider removeAllObjects];
    _rootProviderContainer = nil;
    _observer = nil;
}
// Provider-chain changes are discovered on construction; native KVO rebinding
// remains unavailable in this Foundation implementation.
@end
