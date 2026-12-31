// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@class NSView, NSWindow, NSScreen;
@interface NSAppKitGeometryConversions : NSObject
+ (instancetype)defaultConversions;
- (NSPoint)convertPoint:(NSPoint)point fromView:(NSView *)view toView:(NSView *)destination;
- (NSPoint)convertPoint:(NSPoint)point fromView:(NSView *)view toWindow:(NSWindow *)window;
- (NSPoint)convertPoint:(NSPoint)point fromWindow:(NSWindow *)window toView:(NSView *)view;
- (NSPoint)convertPoint:(NSPoint)point fromWindow:(NSWindow *)source toWindow:(NSWindow *)destination;
- (NSPoint)convertPoint:(NSPoint)point fromWindowToScreen:(NSScreen *)screen;
- (NSPoint)convertPoint:(NSPoint)point fromViewToScreen:(NSScreen *)screen;
- (NSPoint)convertPoint:(NSPoint)point fromScreenToWindow:(NSWindow *)window;
- (NSPoint)convertPoint:(NSPoint)point fromScreenToView:(NSView *)view;
- (NSRect)convertRect:(NSRect)rect fromView:(NSView *)view toView:(NSView *)destination;
- (NSRect)convertRect:(NSRect)rect fromView:(NSView *)view toWindow:(NSWindow *)window;
- (NSRect)convertRect:(NSRect)rect fromWindow:(NSWindow *)window toView:(NSView *)view;
- (NSRect)convertRect:(NSRect)rect fromWindow:(NSWindow *)source toWindow:(NSWindow *)destination;
- (NSRect)convertRect:(NSRect)rect fromWindowToScreen:(NSScreen *)screen;
- (NSRect)convertRect:(NSRect)rect fromScreenToWindow:(NSWindow *)window;
- (NSRect)convertRect:(NSRect)rect fromViewToScreen:(NSScreen *)screen;
- (NSRect)convertRect:(NSRect)rect fromScreenToView:(NSView *)view;
@end
