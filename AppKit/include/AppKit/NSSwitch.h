// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

@class NSColor;
@interface NSSwitch : NSControl {
@private
    NSInteger _presentationStateOverride;
    struct {
        NSInteger startModelState;
        NSPoint startPointInTrackCoordinates;
        signed char everDraggedToDifferentState;
        signed char mustToggleByDistance;
    } _currentTrackingState;
    id _visualProvider;
    id _trackingTouch;
}
- (instancetype)initWithFrame:(NSRect)frame;
@property NSInteger state;
@property (copy) NSString *title;
@property (copy) NSColor *trackColor;
@property NSUInteger controlSize;
@property NSUInteger bezelStyle;
- (void)_toggle;
- (BOOL)accessibilityPerformPress;
- (id)accessibilityValue;
- (id)accessibilityRoleAttribute;
- (void)drawRect:(NSRect)dirtyRect;
@end
