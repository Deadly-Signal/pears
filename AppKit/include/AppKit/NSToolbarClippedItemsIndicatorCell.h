// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSPopUpButtonCell.h>

@interface _NSToolbarClippedItemsIndicatorCell : NSPopUpButtonCell
- (NSPoint)_menuLocationForEvent:(id)event inCellFrame:(NSRect)frame ofView:(NSView *)view;
- (NSInteger)_preferredFocusLocation;
@end
