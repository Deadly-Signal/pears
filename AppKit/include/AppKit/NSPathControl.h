// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <AppKit/NSPathComponentCell.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSObject.h>

@class NSAttributedString;
@class NSColor;
@class NSMenu;
@class NSImage;
@class NSEvent;
@class NSURL;
@class NSPathControlItem;
@class NSPathControl;
@class NSPathComponentCell;
@class NSPathControlAuxiliary;

@protocol NSPathControlDelegate <NSObject>
@optional
- (void)pathControl:(NSPathControl *)pathControl willPopUpMenu:(NSMenu *)menu;
- (void)pathControl:(NSPathControl *)pathControl
 willDisplayPathItem:(NSPathControlItem *)pathItem;
@end

typedef NS_ENUM(NSInteger, NSPathStyle) {
    NSPathStyleStandard = 0,
    NSPathStyleNavigationBar = 1,
    NSPathStylePopUp = 2,
};

// Tahoe stores two drag masks, a delegate, and a private auxiliary object
// after the NSControl superclass. Keep that measured ivar tail intact.
@interface NSPathControl : NSControl {
@private
    unsigned long long _draggingSourceOperationMaskForLocal;
    unsigned long long _draggingSourceOperationMaskForNonLocal;
    __weak id _delegate;
    NSPathControlAuxiliary *_pathAux;
}

@property (nonatomic, getter=isEditable) BOOL editable;
@property (nonatomic, copy) NSArray *allowedTypes;
@property (nonatomic, copy) NSString *placeholderString;
@property (nonatomic, copy) NSAttributedString *placeholderAttributedString;
@property (nonatomic, copy) NSURL *URL;
@property (nonatomic) SEL doubleAction;
@property (nonatomic) NSPathStyle pathStyle;
@property (nonatomic, readonly) NSPathControlItem *clickedPathItem;
@property (nonatomic, copy) NSArray *pathItems;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic, weak) id<NSPathControlDelegate> delegate;
@property (nonatomic, retain) NSMenu *menu;

- (NSArray *)pathComponentCells;
- (void)setPathComponentCells:(NSArray *)cells;
- (void)mouseEntered:(NSEvent *)event;
- (void)mouseExited:(NSEvent *)event;
- (void)updateTrackingAreas;
- (void)setDraggingSourceOperationMask:(unsigned long long)mask forLocal:(BOOL)local;
- (unsigned long long)draggingSourceOperationMaskForLocal:(BOOL)local;
- (unsigned long long)draggingEntered:(id)draggingInfo;
- (unsigned long long)draggingUpdated:(id)draggingInfo;
- (void)draggingExited:(id)draggingInfo;
- (BOOL)performDragOperation:(id)draggingInfo;
- (void)pathCell:(id)cell willPopUpMenu:(NSMenu *)menu;
@end

@interface NSPathControlItem : NSObject
{
@private
    NSPathComponentCell *_cell;
}
@property (nonatomic, readonly, copy) NSURL *URL;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSAttributedString *attributedTitle;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic, readonly, retain) NSPathComponentCell *pathComponentCell;
+ (instancetype)itemWithCell:(NSPathComponentCell *)cell;
- (instancetype)initWithPathComponentCell:(NSPathComponentCell *)cell;
@end
