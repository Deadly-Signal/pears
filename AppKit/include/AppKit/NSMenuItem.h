// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSMenu.h>
#import <Foundation/NSGeometry.h>

@class NSAttributedString;
@class NSImage;
@class NSView;

// Preserve Tahoe's 160-byte instance size, field order, and weak-reference
// slots while implementing the basic desktop menu item state.
@interface NSMenuItem : NSObject <NSCopying> {
@private
    NSMenu *_menu;
    NSString *_title;
    NSString *_keyEquivalent;
    NSString *_uiid;
    id _repObject;
    NSMenu *_submenu;
    id _extraData;
    __weak id _target;
    SEL _action;
    NSInteger _tag;
    unsigned char _keyEquivalentModifierMask;
    unsigned char _imageType;
    struct __miFlags {
        unsigned int keGenerationCount:8;
        unsigned int disabled:1;
        unsigned int isSeparator:1;
        unsigned int hidden:1;
        unsigned int alternate:1;
        unsigned int moreAlternate:1;
        unsigned int singleAlternate:1;
        unsigned int indent:4;
        unsigned int keShareMode:3;
        unsigned int state:2;
        unsigned int destructive:1;
        unsigned int reserved:2;
        unsigned int limitedView:1;
        unsigned int drawingOnlyView:1;
        unsigned int nextItemIsAlternate:1;
        unsigned int blockKE:1;
        unsigned int ignoredForAccessibility:1;
        unsigned int hiddenActiveKE:1;
        unsigned int noRepeatKEs:1;
        unsigned int blockedByScreenTime:1;
        unsigned int submenuParentUnchoosable:1;
        unsigned int allowedForLimitedAppMode:1;
        unsigned int isGroupHeader:1;
        unsigned int allowsKeyEquivalentLocalization:1;
        unsigned int isSystemMenuItem:1;
        unsigned int allowsKeyEquivalentMirroring:1;
        unsigned int isHiddenInRepresentation:1;
        unsigned int isBeingCopied:1;
        unsigned int disabledHotKeyKE:1;
        unsigned int ignoreHotKey:1;
        unsigned int keOverridesHotKey:1;
    } _miFlags;
    signed char __isAppleMenuItem;
    id _remoteAccessibilityParent;
    __weak NSMenu *_accessibilitySubmenu;
    __weak id _remoteAccessibilityView;
    NSRect __accessibilityFrame;
}
+ (instancetype)separatorItem;
- (instancetype)initWithTitle:(NSString *)title
                        action:(SEL)action
                 keyEquivalent:(NSString *)keyEquivalent;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSAttributedString *attributedTitle;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *keyEquivalent;
@property (nonatomic) unsigned long long keyEquivalentModifierMask;
@property (nonatomic) signed char allowsKeyEquivalentWhenHidden;
@property (nonatomic, readonly) SEL action;
@property (nonatomic) NSInteger tag;
@property (nonatomic, readonly, getter=isEnabled) BOOL enabled;
@property (nonatomic, getter=isHidden) BOOL hidden;
@property (nonatomic, readonly, getter=isHiddenOrHasHiddenAncestor) BOOL hiddenOrHasHiddenAncestor;
@property (nonatomic, getter=isAlternate) BOOL alternate;
@property (nonatomic, strong) NSImage *image;
@property (nonatomic, strong) NSImage *onStateImage;
@property (nonatomic, strong) NSImage *offStateImage;
@property (nonatomic, strong) NSImage *mixedStateImage;
@property (nonatomic, copy) NSString *toolTip;
@property (nonatomic) NSInteger indentationLevel;
@property (nonatomic) NSInteger state;
@property (nonatomic, getter=isHiddenInRepresentation) BOOL hiddenInRepresentation;
@property (nonatomic, readonly, getter=isSeparatorItem) BOOL separatorItem;
@property (nonatomic, readonly) NSMenu *menu;
@property (nonatomic, weak) id target;
@property (nonatomic, strong) NSMenu *submenu;
@property (nonatomic, strong) NSView *view;
@property (nonatomic, readonly) BOOL hasSubmenu;
- (void)setAction:(SEL)action;
- (id)representedObject;
- (void)setRepresentedObject:(id)object;
- (void)setEnabled:(BOOL)enabled;
- (void)setMenu:(NSMenu *)menu;
- (id)copyWithZone:(NSZone *)zone;
@end
