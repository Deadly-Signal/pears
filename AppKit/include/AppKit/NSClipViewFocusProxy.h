// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSGeometry.h>
#import <AppKit/NSViewFocusProxy.h>
@class NSClipView;
@interface NSClipViewFocusProxy : NSViewFocusProxy
@property (readonly, weak) NSClipView *clipView;
@property NSPoint contentOffset;
@property (readonly) NSSize contentSize;
@property (readonly) NSSize visibleSize;
@property (readonly) id coordinateSpace;
- (double)_pageScrollDistance:(unsigned long long)distance;
- (signed char)scrollHeading:(unsigned long long)heading;
- (NSPoint)targetScrollOffset:(unsigned long long)offset;
@end
