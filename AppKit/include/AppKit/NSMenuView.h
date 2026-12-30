// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@class NSMenu;
@class NSMenuItem;

// Legacy menu item container. Additional state lives in associated objects so
// the Tahoe superclass instance layout remains untouched.
@interface NSMenuView : NSView
- (instancetype)initWithFrame:(NSRect)frame menu:(NSMenu *)menu;
@property (nonatomic, readonly) NSMenu *menu;
@property (nonatomic, weak) NSMenuItem *highlightedItem;
@property (nonatomic, getter=isHorizontal) BOOL horizontal;
- (NSMenuItem *)itemAtIndex:(NSInteger)index;
- (NSInteger)indexOfItemAtPoint:(NSPoint)point;
- (void)menuDidChange;
- (void)itemChanged:(NSMenuItem *)item;
- (void)itemChanged:(NSMenuItem *)item atIndex:(NSInteger)index;
- (void)mouseMoved:(id)event;
- (void)mouseEntered:(id)event;
- (void)mouseDown:(id)event;
- (void)mouseDragged:(id)event;
- (void)mouseUp:(id)event;
@end
