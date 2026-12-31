// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSMenuItem;

@interface NSMenuItemViewer : NSView {
@private
    NSMenuItem *_menuItem;
    NSView *_menuItemView;
    struct {
        unsigned int settingSize:1;
        unsigned int drawnFromCarbon:1;
        unsigned int installedWidthConstraints:1;
        unsigned int suppressingImplCallbacks:1;
        unsigned int reserved:28;
    } _menuItemViewerFlags;
    void *_hiView;
    NSSize _minimumViewSize;
    id _rememberedFirstResponder;
    signed char _highlighted;
}
- (instancetype)initWithFrame:(NSRect)frame forMenuItem:(NSMenuItem *)item;
@property (nonatomic, readonly) NSMenuItem *menuItem;
@property (nonatomic, retain, setter=_setMenuItemView:) NSView *_menuItemView;
@property (nonatomic, getter=isHighlighted) signed char highlighted;
- (void)update;
- (void)mouseEntered:(id)event;
- (void)mouseExited:(id)event;
- (void)mouseDown:(id)event;
@end
