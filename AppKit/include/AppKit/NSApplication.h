// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSResponder.h>
#import <AppKit/NSEvent.h>

@class NSApplication;
@class NSDate;
@class NSString;
extern NSApplication *NSApp;

// Minimal run loop; launch policy and application activation are pending.
@interface NSApplication : NSResponder
+ (NSApplication *)sharedApplication;
- (void)finishLaunching;
- (void)run;
- (NSEvent *)nextEventMatchingMask:(NSEventMask)mask untilDate:(NSDate *)expiration
                            inMode:(NSString *)mode dequeue:(BOOL)dequeue;
- (void)postEvent:(NSEvent *)event atStart:(BOOL)atStart;
- (void)sendEvent:(NSEvent *)event;
- (BOOL)isRunning;
- (void)stop:(id)sender;
@end
