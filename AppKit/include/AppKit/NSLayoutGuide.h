// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>

@class NSString;
@class NSView;
@class NSLayoutXAxisAnchor;
@class NSLayoutYAxisAnchor;
@class NSLayoutDimension;

// Tahoe 26 x86-64 layout measured from the dyld shared-cache class metadata.
@interface NSLayoutGuide : NSObject {
@private
    __weak NSView *_owningView;
    NSString *_identifier;
    id _minYVariable;
    id _minXVariable;
    id _widthVariable;
    id _heightVariable;
    NSLayoutXAxisAnchor *_left;
    NSLayoutXAxisAnchor *_right;
    NSLayoutXAxisAnchor *_leading;
    NSLayoutXAxisAnchor *_trailing;
    NSLayoutYAxisAnchor *_top;
    NSLayoutYAxisAnchor *_bottom;
    NSLayoutDimension *_width;
    NSLayoutDimension *_height;
    NSLayoutXAxisAnchor *_centerX;
    NSLayoutYAxisAnchor *_centerY;
    NSRect _frame;
    NSRect _internalFrame;
    long long _piercingToken;
    id _systemConstraints;
    unsigned int _guideFlags;
}

@property (nonatomic, weak) NSView *owningView;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, readonly) NSRect frame;
@property (nonatomic, readonly) NSRect layoutFrame;
@property (nonatomic, readonly) NSRect bounds;
@property (nonatomic, readonly) NSLayoutXAxisAnchor *leadingAnchor;
@property (nonatomic, readonly) NSLayoutXAxisAnchor *trailingAnchor;
@property (nonatomic, readonly) NSLayoutXAxisAnchor *leftAnchor;
@property (nonatomic, readonly) NSLayoutXAxisAnchor *rightAnchor;
@property (nonatomic, readonly) NSLayoutYAxisAnchor *topAnchor;
@property (nonatomic, readonly) NSLayoutYAxisAnchor *bottomAnchor;
@property (nonatomic, readonly) NSLayoutDimension *widthAnchor;
@property (nonatomic, readonly) NSLayoutDimension *heightAnchor;
@property (nonatomic, readonly) NSLayoutXAxisAnchor *centerXAnchor;
@property (nonatomic, readonly) NSLayoutYAxisAnchor *centerYAnchor;

- (void)setFrame:(NSRect)frame;
- (void)removeFromOwningView;
- (NSArray *)constraintsAffectingLayoutForOrientation:(NSInteger)orientation;
- (BOOL)hasAmbiguousLayout;
@end
