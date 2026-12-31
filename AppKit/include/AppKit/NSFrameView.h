// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>

@class NSString;
@class NSCell;
@class NSButton;
@class NSMutableArray;

@interface NSFrameView : NSView {
@private
    unsigned long long styleMask;
    NSString *_title;
    NSString *_subtitle;
    NSCell *titleCell;
    NSButton *closeButton;
    NSButton *zoomButton;
    NSButton *minimizeButton;
    signed char resizeByIncrement;
    signed char ___available_for_whatever;
    unsigned char __unused_wasTabViewCount;
    NSSize resizeParameter;
    NSMutableArray *edgeResizingTrackingAreas;
}
@property unsigned long long styleMask;
+ (NSRect)contentRectForFrameRect:(NSRect)rect styleMask:(unsigned long long)mask;
+ (NSRect)frameRectForContentRect:(NSRect)rect styleMask:(unsigned long long)mask;
- (NSRect)contentRect;
- (NSRect)titlebarRect;
- (void)tile;
- (void)setTitle:(NSString *)title;
- (NSString *)title;
- (void)setSubtitle:(NSString *)subtitle;
- (NSString *)subtitle;
@end
