// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

@class NSImage;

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
    id __bezelView;
}

+ (instancetype)imageViewWithImage:(NSImage *)image;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic) unsigned long long imageAlignment;
@property (nonatomic) unsigned long long imageScaling;
@property (nonatomic) unsigned long long imageFrameStyle;
@end
