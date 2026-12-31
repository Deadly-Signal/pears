// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSVisualEffectView.h>
#import <Foundation/NSGeometry.h>

@interface NSPopoverFrame : NSVisualEffectView {
@private
    id _privatePopoverFrameData;
    struct {
        unsigned int useDragWindowAppearance : 1;
        unsigned int unused1 : 1;
        unsigned int unused2 : 1;
        unsigned int unused3 : 1;
        unsigned int unused4 : 1;
        unsigned int unused5 : 1;
        unsigned int shouldInsetForAnchor : 1;
        unsigned int wantsDragWindowAppearance : 1;
        unsigned int _reserved : 24;
    } _flags;
    signed char _usesLayerMasking;
    signed char _hasFullSizeContent;
}
@property (nonatomic) unsigned long long anchorEdge;
@property (nonatomic) NSSize anchorSize;
@property (nonatomic) NSEdgeInsets contentInset;
@property (nonatomic) NSPoint anchorPoint;
@property (nonatomic) signed char shouldInsetForAnchor;
@property (nonatomic, setter=_setWantsDragWindowAppearance:) signed char _wantsDragWindowAppearance;
@property (nonatomic, retain) id rangeOfInterest1;
@property (nonatomic, retain) id rangeOfInterest2;
@property (nonatomic) signed char usesLayerMasking;
@property (nonatomic) signed char hasFullSizeContent;
+ (NSRect)contentRectForFrameRect:(NSRect)rect appearance:(id)appearance
                       anchorSize:(NSSize)size contentInset:(NSEdgeInsets)inset;
+ (NSRect)frameRectForContentRect:(NSRect)rect appearance:(id)appearance
                       anchorSize:(NSSize)size contentInset:(NSEdgeInsets)inset;
- (instancetype)initWithFrame:(NSRect)frame;
- (void)drawRect:(NSRect)rect;
@end
