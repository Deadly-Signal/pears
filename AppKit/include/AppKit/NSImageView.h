// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

@class NSImage;
@class NSMenuItem;
@class NSImageSymbolConfiguration;
@class _NSImageBezelView;

typedef unsigned long long NSImageScaling;
enum {
    NSImageScaleProportionallyDown = 0,
    NSImageScaleAxesIndependently = 1,
    NSImageScaleNone = 2,
    NSImageScaleProportionallyUpOrDown = 3,
};

typedef unsigned long long NSImageAlignment;
enum {
    NSImageAlignCenter = 0,
    NSImageAlignTop = 1,
    NSImageAlignTopLeft = 2,
    NSImageAlignTopRight = 3,
    NSImageAlignLeft = 4,
    NSImageAlignBottom = 5,
    NSImageAlignBottomLeft = 6,
    NSImageAlignBottomRight = 7,
    NSImageAlignRight = 8,
};

typedef unsigned long long NSImageFrameStyle;
enum {
    NSImageFrameNone = 0,
    NSImageFramePhoto = 1,
    NSImageFrameGrayBezel = 2,
    NSImageFrameGroove = 3,
    NSImageFrameButton = 4,
};

// The selected display surface retains Tahoe's NSControl superclass and its
// measured NSImageView tail layout. Non-layout properties use associated data.
@interface NSImageView : NSControl {
@private
    struct {
        unsigned int _hasImageSubview : 1;
        unsigned int _usesSubview : 1;
        unsigned int _hasCachedUsesSubview : 1;
        unsigned int _isObservingIconAppearance : 1;
        unsigned int _unused : 21;
        unsigned int _rejectsMultiFileDrops : 1;
        unsigned int _compatibleScalingAndAlignment : 1;
        unsigned int _reserved : 1;
        unsigned int _overridesDrawing : 1;
        unsigned int _allowsCutCopyPaste : 1;
        unsigned int _editable : 1;
        unsigned int _placeholderPropertyPrecedence : 1;
    } _ivFlags;
    id _target;
    SEL _action;
    long long _preferredImageDynamicRange;
    _NSImageBezelView *__bezelView;
}

+ (instancetype)imageViewWithImage:(NSImage *)image;
@property (nonatomic, retain) NSImage *image;
// The image destination is aligned within the frame's content area after the
// selected scaling rule is applied. Invalid enum values use the documented
// centered/default behavior implemented by this slice.
@property (nonatomic) NSImageAlignment imageAlignment;
@property (nonatomic) NSImageScaling imageScaling;
// Frames consume an inset from bounds before image scaling and alignment.
@property (nonatomic) NSImageFrameStyle imageFrameStyle;
@property (nonatomic, copy) NSColor *templateTintColor;
@property (nonatomic, copy) NSColor *contentTintColor;
@property (nonatomic, copy) NSImageSymbolConfiguration *symbolConfiguration;
@property (nonatomic) long long preferredImageDynamicRange;
- (void)sizeToFit;
- (NSSize)intrinsicContentSize;
- (struct CGRect)_drawingRectForImage;
// Interaction flags are independent of the image's drawing configuration.
@property (nonatomic, getter=isEditable) signed char editable;
@property (nonatomic) signed char allowsCutCopyPaste;
@property (nonatomic) signed char animates;
- (signed char)validateMenuItem:(NSMenuItem *)item;
- (void)copy:(id)sender;
- (void)cut:(id)sender;
- (void)paste:(id)sender;
// Called when the system's icon appearance configuration changes.
- (void)_iconAppearanceConfigurationDidChange:(id)change;
- (NSString *)accessibilityLabel;
- (signed char)_rejectsMultiFileDrops;
- (void)_setRejectsMultiFileDrops:(signed char)rejects;
- (signed char)wantsUpdateLayer;
- (void)updateLayer;
- (id)asynchronousPreparation:(id)preparation
    prepareResultUsingParameters:(id)parameters;
- (void)asynchronousPreparationDidChangePreparedResult:(id)result;
- (unsigned long long)draggingEntered:(id)sender;
- (unsigned long long)draggingSourceOperationMaskForLocal:(BOOL)local;
- (BOOL)performDragOperation:(id)sender;
- (void)registerForDrags;
@end
