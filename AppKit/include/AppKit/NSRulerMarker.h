// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>

@class NSImage;
@class NSRulerView;
@class NSEvent;

// Tahoe 26 x86-64 layout: 0x38 bytes of fields after NSObject's isa, padded
// to a 0x40-byte instance extent. Keep field order and flag width stable.
@interface NSRulerMarker : NSObject <NSCopying, NSCoding> {
@private
    NSImage *_image;
    NSPoint _imageOrigin;
    id _representedObject;
    __weak NSRulerView *_ruler;
    double _location;
    struct {
        unsigned int movable : 1;
        unsigned int removable : 1;
        unsigned int dragging : 1;
        unsigned int pinned : 1;
        unsigned int _reserved : 28;
    } _rFlags;
}

- (instancetype)initWithRulerView:(NSRulerView *)ruler
                    markerLocation:(double)location
                             image:(NSImage *)image
                       imageOrigin:(NSPoint)origin;

@property (nonatomic, readonly, weak) NSRulerView *ruler;
@property (nonatomic) double markerLocation;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic) NSPoint imageOrigin;
@property (nonatomic, getter=isMovable) signed char movable;
@property (nonatomic, getter=isRemovable) signed char removable;
@property (nonatomic, getter=isPinned) signed char pinned;
@property (nonatomic, readonly, getter=isDragging) signed char dragging;
@property (nonatomic, retain) id<NSCopying> representedObject;
@property (nonatomic, readonly) NSRect imageRectInRuler;
@property (nonatomic, readonly) double thicknessRequiredInRuler;

- (id)accessibilityRoleAttribute;
- (id)accessibilityValueAttribute;
- (id)accessibilityLabelAttribute;
- (id)accessibilityPositionAttribute;
- (id)accessibilityParentAttribute;
- (id)accessibilityActionNames;
- (void)accessibilityPerformAction:(id)action;

- (void)drawRect:(NSRect)rect;
- (signed char)trackMouse:(NSEvent *)event adding:(signed char)adding;
@end
