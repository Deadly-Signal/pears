// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>

@interface NSRunningApplication : NSObject
+ (instancetype)runningApplicationWithProcessIdentifier:(int)processIdentifier;
@property (nonatomic, readonly) int processIdentifier;
@property (nonatomic, readonly, copy) NSString *bundleIdentifier;
@property (nonatomic, readonly, copy) NSURL *bundleURL;
@property (nonatomic, readonly, getter=isActive) BOOL active;
@property (nonatomic, readonly, getter=isFinishedLaunching) BOOL finishedLaunching;
@property (nonatomic, readonly, getter=isTerminated) BOOL terminated;
- (BOOL)activateWithOptions:(unsigned long long)options;
- (BOOL)terminate;
- (BOOL)forceTerminate;
@end
