// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSMenu.h>
#import <Foundation/NSGeometry.h>

// Preserve Tahoe's 160-byte instance size, field order, and weak-reference
// slots while implementing the basic desktop menu item state.
@interface NSMenuItem : NSObject {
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
    struct { unsigned int words[2]; } _miFlags;
    signed char __isAppleMenuItem;
    id _remoteAccessibilityParent;
    __weak NSMenu *_accessibilitySubmenu;
    __weak id _remoteAccessibilityView;
    NSRect __accessibilityFrame;
}
- (instancetype)initWithTitle:(NSString *)title
                        action:(SEL)action
                 keyEquivalent:(NSString *)keyEquivalent;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *keyEquivalent;
@property (nonatomic) unsigned long long keyEquivalentModifierMask;
@property (nonatomic, readonly) SEL action;
@property (nonatomic) NSInteger tag;
@property (nonatomic, readonly, getter=isEnabled) BOOL enabled;
@property (nonatomic, readonly) NSMenu *menu;
@property (nonatomic, weak) id target;
@property (nonatomic, strong) NSMenu *submenu;
@property (nonatomic, readonly) BOOL hasSubmenu;
- (void)setAction:(SEL)action;
- (id)representedObject;
- (void)setRepresentedObject:(id)object;
- (void)setEnabled:(BOOL)enabled;
- (void)setMenu:(NSMenu *)menu;
@end
