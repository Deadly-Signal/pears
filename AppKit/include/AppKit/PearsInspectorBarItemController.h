// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSInspectorBar.h>
#import <Foundation/NSObject.h>

@class NSComboBox;
@class NSColorWell;
@class NSPopUpButton;
@class NSSegmentedControl;
@class NSInspectorBarState;
@class NSMenu;

@interface __NSInspectorBarItemController : NSObject <NSInspectorBarItemController> {
@private
    NSInspectorBar *_inspectorBar;
    id _client;
    NSString *_lastAction;
    id _lastActionConfig;
    NSPopUpButton *stylePopup;
    NSPopUpButton *fontFamilyPopup;
    NSPopUpButton *fontFacePopup;
    NSComboBox *fontSizeComboBox;
    NSColorWell *foregroundColorWell;
    NSColorWell *backgroundColorWell;
    NSSegmentedControl *textStyleSwitches;
    NSSegmentedControl *alignmentSwitches;
    NSView *horizontalAlignmentContainer;
    __weak NSSegmentedControl *horizontalAlignmentLCRSwitches;
    __weak NSSegmentedControl *horizontalAlignmentJSwitches;
    NSPopUpButton *lineSpacingPopup;
    NSPopUpButton *listPopup;
    struct {
        unsigned int _interfaceLoaded:1;
        unsigned int _alignment:1;
        unsigned int _backgroundColor:1;
        unsigned int _multipleRanges:1;
        unsigned int _textStorage:1;
        unsigned int _typingAttributes:1;
        unsigned int _textView:1;
        unsigned int _styleInvalidated:1;
        unsigned int _userFontSectionInvalidated:1;
        unsigned int _mainFontSectionInvalidated:1;
        unsigned int _forceUpdatingTypeface:1;
        unsigned int _lineSpaceSheet:1;
        unsigned int _clientIsAsync:1;
        unsigned int _reserved:19;
        unsigned int _shouldConfirmLastActionBeforeCheckingFallback:1;
    } _flags;
    signed char _fullyJustified;
    NSInspectorBarState *_inspectorState;
}
@property (nonatomic) signed char fullyJustified;
@property (retain, nonatomic) NSInspectorBarState *inspectorState;
@property (readonly) id client;
@property (retain) NSPopUpButton *stylePopup;
@property (retain) NSPopUpButton *fontFamilyPopup;
@property (retain) NSPopUpButton *fontFacePopup;
@property (retain) NSComboBox *fontSizeComboBox;
@property (retain) NSColorWell *foregroundColorWell;
@property (retain) NSColorWell *backgroundColorWell;
@property (retain) NSSegmentedControl *textStyleSwitches;
@property (retain) NSSegmentedControl *alignmentSwitches;
@property (retain) NSView *horizontalAlignmentContainer;
@property (weak) NSSegmentedControl *horizontalAlignmentLCRSwitches;
@property (weak) NSSegmentedControl *horizontalAlignmentJSwitches;
@property (retain) NSPopUpButton *lineSpacingPopup;
@property (retain) NSPopUpButton *listPopup;
- (instancetype)initWithInspectorBar:(NSInspectorBar *)bar;
- (BOOL)inspectorBarItemCanBeDetached:(id)item;
- (BOOL)inspectorBarItemDetachesFirst:(id)item;
- (void)menuNeedsUpdate:(NSMenu *)menu;
- (void)supportedInspectorItemViewsDidLoad;
- (void)updateSelectedAttributes;
- (id)viewForInspectorBarItem:(id)item;
@end
