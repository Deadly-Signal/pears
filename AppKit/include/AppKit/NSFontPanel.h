// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSPanel.h>

@class NSFont;
@class NSFontManager;
@class NSArray;
@class NSToolbar;

@interface NSFontPanel : NSPanel {
@private
    id _familyToFaceConstraint;
    NSFontManager *_manager;
    NSArray *_collectionNames;
    id _selection;
    void *_carbonNotification;
    id _targetObject;
    id _familyList;
    id _faceList;
    id _sizeList;
    id _mainCollectionList;
    id _sizeField;
    id _sizeSlider;
    id _sizeSliderBox;
    id _preview;
    id _previewContainer;
    id _mainSplitView;
    id _mmCollectionList;
    id _mmFamilyList;
    id _mmFaceList;
    id _mmSizeList;
    id _fullSizeHeightConstraint;
    id _searchField;
    id _fixedListButton;
    id _sliderButton;
    NSView *_accessoryView;
    struct {
        unsigned int setFontChange : 1;
        unsigned int setFontAttributeChange : 1;
        unsigned int _delRespFamily : 1;
        unsigned int _delRespFace : 1;
        unsigned int _delRespSize : 1;
        unsigned int _delRespColl : 1;
        unsigned int _collectionDisabled : 1;
        unsigned int _sizeDisabled : 1;
        unsigned int _faceDisabled : 1;
        unsigned int showEffects : 1;
        unsigned int _uiMode : 8;
        unsigned int _miniMode : 1;
        unsigned int _reserved : 13;
    } _fpFlags;
    id _regularModeBox;
    id _miniModeBox;
    id _sizeBox;
    id _collectionLabel;
    id _sizeLabel;
    id _faceDivider;
    id _familyLabel;
    id _sizeStyleButton;
    id _newSizeField;
    id _editSizeList;
    id _editSizeListBox;
    id _editSizeSliderBox;
    id _editSizeSliderMaxField;
    id _editSizeSliderMinField;
    id _sizeEditWindow;
    id _availableSizes;
    id _addCollectionButton;
    id _removeCollectionButton;
    double _fontPanelPreviewHeight;
    id _typographyPanel;
    id _actionButton;
    id _fontEffectsBox;
    int _sizeStyle;
    NSToolbar *_fontPanelToolbar;
    id _fontPanelContentView;
    long long _currentModeMask;
}
+ (instancetype)sharedFontPanel;
+ (BOOL)sharedFontPanelExists;
- (NSFont *)panelConvertFont:(NSFont *)font;
- (void)setPanelFont:(NSFont *)font isMultiple:(BOOL)isMultiple;
@property (nonatomic, readonly) NSFont *panelFont;
@property (nonatomic, readonly) NSFont *previewFont;
@property (nonatomic, readonly, getter=isMultiple) BOOL multiple;
/// Returns the associated font manager's conversion, or the input font if no manager is available.
@property (nonatomic, getter=isEnabled) BOOL enabled;
@property (nonatomic) BOOL worksWhenModal;
@property (nonatomic, retain) NSView *accessoryView;
- (void)setPanelFont:(NSFont *)font isMultiple:(BOOL)isMultiple;
- (void)setPreviewFont:(NSFont *)font;
- (void)setTarget:(id)target;
- (id)target;
- (void)setAction:(SEL)action;
- (SEL)action;
- (BOOL)sendAction;
@end
