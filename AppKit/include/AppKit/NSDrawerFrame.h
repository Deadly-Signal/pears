// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSFrameView.h>
@class NSWindow;
@interface NSDrawerFrame : NSFrameView {
@private
    long long trackingTag;
    unsigned long long drawerEdge;
    signed char registeredForEdgeChanges;
    signed char _unused;
}
- (instancetype)initWithFrame:(NSRect)frame styleMask:(unsigned long long)mask owner:(id)owner;
- (NSRect)contentRect;
- (void)setEdge:(unsigned long long)edge;
- (void)drawerDidOpen:(id)sender;
- (void)drawerDidClose:(id)sender;
@end
