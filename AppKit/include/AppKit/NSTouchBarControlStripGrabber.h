// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <AppKit/NSEdgeInsets.h>
@class CALayer;
@interface NSTouchBarControlStripGrabber : NSView {
    __weak id _target; SEL _action; long long _state; signed char _highlighted;
    CALayer *_backgroundLayer; CALayer *_upperChevronLayer; CALayer *_lowerChevronLayer;
    NSEdgeInsets _alignmentRectInsets; signed char _enabled;
}
@property (copy) NSString *identifier;
@property (getter=isHighlighted) signed char highlighted;
@property (weak) id target;
@property SEL action;
@property (getter=isEnabled) signed char enabled;
@property long long state;
@property NSEdgeInsets alignmentRectInsets;
- (void)prepareForReuse;
- (void)applyLayoutAttributes:(id)attributes;
- (void)layoutLayers;
- (void)handlePress:(id)press;
@end
