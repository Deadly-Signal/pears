// SPDX-License-Identifier: MIT
#import <AppKit/NSServicesMonitor.h>
#import <AppKit/NSServiceMaster.h>
#import <Foundation/NSArray.h>
#import <objc/runtime.h>

@implementation NSServicesMonitor
+ (id)monitorWithObserver:(id)observer { return [self monitorWithObserver:observer presentationMode:nil]; }
+ (id)monitorWithObserver:(id)observer availablePresentationMode:(id)mode
{
    NSServicesMonitor *monitor = [[self alloc] initWithObserver:observer presentationMode:nil];
    monitor->_availablePresentationMode = [mode copy];
    return monitor;
}
+ (id)monitorWithObserver:(id)observer bundleURL:(id)url
{
    NSServicesMonitor *monitor = [[self alloc] initWithObserver:observer presentationMode:nil];
    monitor->_bundleURL = url;
    return monitor;
}
+ (id)monitorWithObserver:(id)observer presentationMode:(id)mode
{
    return [[self alloc] initWithObserver:observer presentationMode:mode];
}
- (id)initWithObserver:(id)observer presentationMode:(id)mode
{
    if ((self = [super init])) {
        _observer = observer;
        _presentationMode = [mode copy];
        _isActive = 1;
    }
    return self;
}
- (NSArray *)services
{
    if (!_isActive)
        return [NSArray array];
    // This is a stable snapshot of services registered in this process. A
    // system-wide registry and change-notification client are not available.
    return [[NSServiceMaster sharedServiceMaster] registeredServiceObjects];
}
- (NSArray *)orderedServices { return self.services; }
- (void)cancel { _isActive = 0; _isRegisteredForNotifications = 0; _observer = nil; }
- (void)servicesDidChange:(id)change
{
    (void)change;
    if (_isActive && [_observer respondsToSelector:@selector(servicesDidChange:)])
        [_observer servicesDidChange:self];
}
@end
