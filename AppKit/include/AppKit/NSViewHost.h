// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSEdgeInsets.h>
@class NSView, NSResponder, NSViewHostingTraits;
@interface NSViewHost : NSObject {
@private id _context;
@private id _layerHost;
@private __weak id _delegate;
}
@property (readonly) id layerHost;
@property (readonly) NSSize intrinsicContentSize;
@property (readonly) NSEdgeInsets alignmentRectInsets;
@property (readonly) NSResponder *firstResponder;
@property (copy) NSViewHostingTraits *hostingTraits;
- (instancetype)initWithView:(NSView *)view traits:(NSViewHostingTraits *)traits delegate:(id)delegate;
- (signed char)handleEvent:(id)event;
- (signed char)makeFirstResponder:(NSResponder *)responder;
- (void)sendEvents:(id)events;
- (void)update;
- (void)viewHostingContextNeedsUpdate:(id)update;
@end
