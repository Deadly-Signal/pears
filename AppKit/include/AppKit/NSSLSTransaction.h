// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@interface NSSLSTransaction : NSObject
+ (instancetype)currentTransaction;
- (void)entangleHandle:(id)handle;
- (void)entangleContext:(id)context;
- (void)enqueueSerializedUpdatesUsingBlock:(void (^)(void))block;
@end
