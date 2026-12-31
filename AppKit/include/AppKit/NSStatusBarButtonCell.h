// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSButtonCell.h>
#import <AppKit/NSEdgeInsets.h>

@class NSMenu, NSStatusBar;

@interface NSStatusBarButtonCell : NSButtonCell {
@private
    NSStatusBar *_fStatusBar;
    NSMenu *_fStatusMenu;
    signed char _fDoubleClick;
    SEL _fDoubleAction;
    NSEdgeInsets _selectionInset;
    unsigned int _looksDisabled : 1;
    unsigned int _actsOnRightMouseDown : 1;
    unsigned int _actsOnRightMouseUp : 1;
    unsigned int _reservedFlags : 29;
    signed char _appOverrodeHighlightsBy;
}
- (instancetype)init;
- (NSStatusBar *)statusBar;
- (void)setStatusBar:(NSStatusBar *)statusBar;
- (NSMenu *)statusMenu;
- (void)setStatusMenu:(NSMenu *)menu;
- (signed char)looksDisabled;
- (void)setLooksDisabled:(signed char)disabled;
- (NSEdgeInsets)selectionInset;
- (void)setSelectionInset:(NSEdgeInsets)inset;
- (SEL)doubleAction;
- (void)setDoubleAction:(SEL)action;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
@end
