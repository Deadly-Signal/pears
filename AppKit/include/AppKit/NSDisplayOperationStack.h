// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
#import <CoreGraphics/CGGeometry.h>
@interface _NSDisplayOperationStack : NSObject
+ (signed char)anyThreadHasActiveDisplayOperationForWindow:(id)window;
+ (id)currentThreadDisplayOperationStack;
- (unsigned long long)count;
- (void)enterDisplayOperationForWindow:(id)window windowRegion:(id)region;
- (void)exitDisplayOperationForWindow:(id)window;
- (id)windowBeingDrawn;
@end
