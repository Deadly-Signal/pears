// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSMenu;
@class NSStatusBar;
@class NSStatusBarButton;
@class NSString;
@class NSImage;
@class NSAttributedString;
@class NSView;
@class NSSet;
@class NSAppearance;
@class NSStatusBarWindow;
@class NSStatusItemNavigationController;

@interface NSStatusItem : NSObject {
@private
    NSStatusBar *_fStatusBar;
    double _fLength;
    NSStatusBarWindow *_fWindow;
    NSView *_fView;
    int _fPriority;
    id _statusItemMenu;
    NSSet *_replicants;
    NSString *_displayIdentifier;
    long long _systemInsertOrder;
    unsigned long long _behavior;
    NSStatusItemNavigationController *_navigationController;
    NSAppearance *_appearance;
    NSString *_defaultAutosaveName;
    NSString *_autosaveName;
    id _delegate;
    double _internalItemPadding;
    NSRect _unadjustedSelectedContentFrame;
    long long _selectedContentFrameOptions;
    NSStatusItem *_activeItem;
    struct {
        unsigned int isReplicant : 1;
        unsigned int customView : 1;
        unsigned int highlightMode : 1;
        unsigned int hasAlternateImage : 1;
        unsigned int visible : 1;
        unsigned int hasTemporaryVisibilityState : 1;
        unsigned int temporarilyVisible : 1;
        unsigned int backgroundStyle : 4;
        unsigned int pendingReplicantDisplay : 1;
        unsigned int appearsActive : 1;
        unsigned int updatingReplicant : 1;
        unsigned int didInactiveTemplateStyling : 1;
        unsigned int needsAdditionalReplicantUpdate : 1;
        unsigned int disableReplicantDirtying : 1;
        unsigned int isAppleItem : 1;
        unsigned int neverClip : 1;
        unsigned int ready : 1;
        unsigned int hasNavigationHighlight : 1;
        unsigned int isButtonHighlighted : 1;
        unsigned int hideFromBar : 1;
        unsigned int disallowShadow : 1;
        unsigned int clientDrawsShadow : 1;
    } _flags;
}

@property (nonatomic) double length;
@property (nonatomic, retain) NSMenu *menu;
@property (nonatomic, getter=isVisible) signed char visible;
@property (nonatomic, readonly, weak) NSStatusBar *statusBar;
@property (nonatomic, readonly) NSStatusBarButton *button;
@property (nonatomic, retain) NSView *view;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *toolTip;
@property (nonatomic, getter=isEnabled) signed char enabled;
@property (nonatomic, assign) id target;
@property (nonatomic) SEL action;
@property (nonatomic) SEL doubleAction;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic, retain) NSImage *alternateImage;
@property (nonatomic, copy) NSString *autosaveName;
@property (nonatomic, readonly, copy) NSString *defaultAutosaveName;
- (signed char)highlightMode;
- (void)setHighlightMode:(signed char)highlightMode;
- (void)popUpStatusItemMenu:(NSMenu *)menu;
- (void)performClick:(id)sender;

@end
