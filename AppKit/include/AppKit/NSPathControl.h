// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSObject.h>

@class NSAttributedString;
@class NSColor;
@class NSMenu;
@class NSURL;
@class NSPathControlItem;
@protocol NSPathControlDelegate;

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
    id _pathAux;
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
@end

@interface NSPathControlItem : NSObject
{
@private
    NSURL *_URL;
    NSString *_title;
    NSAttributedString *_attributedTitle;
    id _image;
}
@property (nonatomic, copy) NSURL *URL;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSAttributedString *attributedTitle;
@property (nonatomic, retain) id image;
@end
