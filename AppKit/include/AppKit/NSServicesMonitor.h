// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSArray;
@class NSString;
@class NSURL;
@protocol NSServicesMonitorObserver <NSObject>
@optional
- (void)servicesDidChange:(id)monitor;
@end
@interface NSServicesMonitor : NSObject {
@private
    id <NSServicesMonitorObserver> _observer;
    NSURL *_bundleURL;
    NSString *_presentationMode;
    NSString *_availablePresentationMode;
    unsigned long long _modificationBarrierStatus;
    int _servicesSeedChangeToken;
    signed char _isRegisteredForNotifications;
    signed char _isActive;
}
@property (readonly) NSArray *services;
@property (readonly) NSArray *orderedServices;
+ (id)monitorWithObserver:(id)observer;
+ (id)monitorWithObserver:(id)observer availablePresentationMode:(NSString *)mode;
+ (id)monitorWithObserver:(id)observer bundleURL:(NSURL *)url;
+ (id)monitorWithObserver:(id)observer presentationMode:(NSString *)mode;
- (id)initWithObserver:(id)observer presentationMode:(NSString *)mode;
- (void)cancel;
- (void)servicesDidChange:(id)change;
@end
