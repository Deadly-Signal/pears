// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSResponder.h>

@class NSApplication;
extern NSApplication *NSApp;

// Minimal run loop; launch policy and application activation are pending.
@interface NSApplication : NSResponder
+ (NSApplication *)sharedApplication;
- (void)finishLaunching;
- (void)run;
- (BOOL)isRunning;
- (void)stop:(id)sender;
@end
