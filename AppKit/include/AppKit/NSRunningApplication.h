// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
@class NSImage;

@interface NSRunningApplication : NSObject
+ (instancetype)runningApplicationWithProcessIdentifier:(int)processIdentifier;
+ (instancetype)runningApplicationWithBundleIdentifier:(NSString *)identifier;
+ (NSArray<NSRunningApplication *> *)runningApplicationsWithBundleIdentifier:
    (NSString *)identifier;
+ (instancetype)runningApplicationWithURL:(NSURL *)url;
@property (nonatomic, readonly) int processIdentifier;
@property (nonatomic, readonly, copy) NSString *bundleIdentifier;
@property (nonatomic, readonly, copy) NSURL *bundleURL;
@property (nonatomic, readonly, copy) NSURL *executableURL;
@property (nonatomic, readonly, retain) NSImage *icon;
@property (nonatomic, readonly) BOOL ownsMenuBar;
@property (nonatomic, readonly, getter=isActive) BOOL active;
@property (nonatomic, readonly, getter=isHidden) BOOL hidden;
@property (nonatomic, readonly, getter=isFinishedLaunching) BOOL finishedLaunching;
@property (nonatomic, readonly, getter=isTerminated) BOOL terminated;
- (BOOL)activateWithOptions:(unsigned long long)options;
- (BOOL)terminate;
- (BOOL)forceTerminate;
- (BOOL)hide;
- (BOOL)unhide;
@end
