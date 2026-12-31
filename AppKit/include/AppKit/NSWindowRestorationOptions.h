// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@protocol NSPersistentUIRestorerDelegation;

@interface NSWindowRestorationOptions : NSObject <NSCopying> {
@private
    signed char restoreToActiveSpacesOnly;
    signed char _launchRestoration;
    id _restorerDelegateStorage;
}
@property (nonatomic) signed char restoreToActiveSpacesOnly;
@property (nonatomic) signed char _launchRestoration;
@property (nonatomic, retain) id<NSPersistentUIRestorerDelegation> _restorerDelegate;
- (signed char)_isLaunchRestoration;
@end
