// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCell.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSImage, NSMenu, NSAttributedString, NSTextView;

// These text attachment base classes are absent from this staged AppKit API.
// Their storage prefix matches the Tahoe classes needed by token attachments.
@interface NSTextAttachmentCell : NSCell {
@protected
    id _attachment;
}
- (instancetype)init;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (NSSize)cellSize;
- (NSSize)cellSizeForBounds:(NSRect)bounds;
@end

@interface NSTextAttachment : NSObject {
@protected
    unsigned char _attachmentStoragePrefix[0x68];
}
@property (nonatomic, retain) NSTextAttachmentCell *attachmentCell;
- (instancetype)init;
@end

@interface NSTokenAttachment : NSTextAttachment {
@private
    __weak id _delegate;
    signed char _needsSeparator;
}
@property (nonatomic, weak) id delegate;
- (instancetype)initWithDelegate:(id)delegate;
- (BOOL)_needsSeparator;
- (void)_setNeedsSeparator:(BOOL)separator;
@end

@interface NSTokenAttachmentCell : NSTextAttachmentCell {
@private
    id _tokenRepresentedObject;
    id _textColor;
    id _view;
    struct {
        unsigned int _selected:1; unsigned int _inSelection:1;
        unsigned int _edgeStyle:2; unsigned int _style:4;
        unsigned int _useTintColor:1; unsigned int _needsSeparator:1;
        unsigned int _subclassOverridesTextAttributes:2;
        unsigned int _reserved:20;
    } _tacFlags;
}
@property (nonatomic) NSUInteger tokenStyle;
@property (nonatomic, readonly, getter=isSelected) BOOL selected;
@property (nonatomic, readonly) BOOL alwaysShowBackground;
@property (nonatomic, readonly) BOOL neverShowSeparator;
@property (nonatomic, retain) id representedObject;
- (BOOL)isEnabled;
- (NSRect)drawingRectForBounds:(NSRect)bounds;
- (NSRect)titleRectForBounds:(NSRect)bounds;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (void)drawTokenWithFrame:(NSRect)frame inView:(id)view;
@end
