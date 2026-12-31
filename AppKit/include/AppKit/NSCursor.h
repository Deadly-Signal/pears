// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSImage.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@interface NSCursor : NSObject {
@private
    NSPoint _hotSpot;
    struct {
        unsigned int onMouseExited : 1;
        unsigned int onMouseEntered : 1;
        unsigned int cursorType : 8;
        unsigned int x3 : 22;
    } _flags;
    id _image;
    NSImage *_imageToDisplay;
}

+ (instancetype)arrowCursor;
+ (instancetype)IBeamCursor;
+ (instancetype)crosshairCursor;
+ (instancetype)pointingHandCursor;
+ (instancetype)openHandCursor;
+ (instancetype)closedHandCursor;
+ (instancetype)contextualMenuCursor;
+ (instancetype)disappearingItemCursor;
+ (instancetype)dragCopyCursor;
+ (instancetype)dragLinkCursor;
+ (instancetype)operationNotAllowedCursor;
+ (instancetype)resizeDownCursor;
+ (instancetype)resizeLeftCursor;
+ (instancetype)resizeLeftRightCursor;
+ (instancetype)resizeRightCursor;
+ (instancetype)resizeUpCursor;
+ (instancetype)resizeUpDownCursor;
+ (instancetype)IBeamForVerticalLayout;
+ (instancetype)currentSystemCursor;
+ (instancetype)currentCursor;
+ (void)hide;
+ (void)unhide;
+ (void)setHiddenUntilMouseMoves:(signed char)moves;
+ (signed char)_isHidden;
+ (void)_markMouseMoved;
+ (void)pop;
@property (class, nonatomic, readonly) NSCursor *currentCursor;

- (instancetype)initWithImage:(NSImage *)image hotSpot:(NSPoint)spot;
- (instancetype)initWithCGImage:(CGImageRef)image
                         hotSpot:(NSPoint)spot;
@property (nonatomic, readonly) NSImage *image;
@property (nonatomic, readonly) NSPoint hotSpot;
@property (nonatomic, readonly, getter=isSetOnMouseEntered) signed char setOnMouseEntered;
@property (nonatomic, readonly, getter=isSetOnMouseExited) signed char setOnMouseExited;
- (void)setOnMouseEntered:(signed char)entered;
- (void)setOnMouseExited:(signed char)exited;
- (void)mouseEntered:(id)event;
- (void)mouseExited:(id)event;
- (void)set;
- (NSCursor *)forceSet;
- (void)push;
- (void)pop;
@end
