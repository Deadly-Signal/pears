// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSActionCell.h>
#import <Foundation/NSURL.h>

@class NSArray, NSMutableArray, NSAnimation, NSColor, NSPathComponentCell, NSPathControlItem,
       NSPopUpButtonCell;

@interface NSPathCell : NSActionCell {
@private
    NSColor *_backgroundColor;
    NSMutableArray *_borderColors;
    NSPathControlItem *_hoveredItem;
    NSPopUpButtonCell *_popUpButtonCell;
    NSRect _currentRect;
    NSAnimation *_animation;
    NSMutableArray *_pathItems;
    SEL _doubleAction;
    id _delegate;
    struct { unsigned int flags : 4; unsigned int reserved : 28; } _piFlags;
    long long _pathStyle;
    NSPathControlItem *_clickedItem;
    NSArray *_allowedTypes;
    NSPopUpButtonCell *_popupButtonCell;
}
- (NSArray *)pathItems;
- (void)setPathItems:(NSArray *)items;
- (NSURL *)URL;
- (void)setURL:(NSURL *)url;
- (NSArray *)pathComponentCells;
- (void)setPathComponentCells:(NSArray *)cells;
- (long long)pathStyle;
- (void)setPathStyle:(long long)style;
- (NSColor *)backgroundColor;
- (void)setBackgroundColor:(NSColor *)color;
- (NSPathComponentCell *)clickedPathComponentCell;
- (NSSize)cellSizeForBounds:(NSRect)bounds;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view;
@end
