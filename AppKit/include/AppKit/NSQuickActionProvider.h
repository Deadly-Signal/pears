// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSArray, NSSet;
@interface _NSQuickActionProvider : NSObject {
@private
    id _observer;
    id _presentation;
    id _legacyServiceSource;
    id _extensionSource;
    id _shortcutsSource;
    signed char _isObservingSources;
    signed char _isObservingConfiguration;
}
+ (instancetype)providerWithObserver:(id)observer presentationMode:(id)mode;
- (instancetype)initWithObserver:(id)observer presentation:(id)presentation;
- (void)cancel;
- (void)configurationDidChange:(id)change;
- (id)beginConfiguration;
@property (nonatomic, readonly) NSArray *allOrderedQuickActions;
@property (nonatomic, readonly) NSArray *activeOrderedQuickActions;
@property (nonatomic, readonly) NSSet *allQuickActions;
@property (nonatomic, readonly) NSSet *activeQuickActions;
@end
