// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>

@interface NSGlobalPreferenceTransition : NSObject {
@private
    id _completionBlock;
}
+ (instancetype)transition;
+ (instancetype)localTransition;
- (instancetype)initTransition;
- (void)postChangeNotification:(unsigned long long)notification completionHandler:(void (^)(void))handler;
@end

@interface NSLocalGlobalPreferenceTransition : NSObject {
@private
    unsigned long long _overlaySpaceID;
    NSArray *_overlays;
}
+ (instancetype)localTransition;
- (instancetype)initLocalTransition;
- (void)endTransitionWithoutPosting;
@end
