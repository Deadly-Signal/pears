// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSPopUpButtonCell.h>

@class NSToolbarItemViewer;
@interface _NSToolbarItemViewerLabelCellPopUpCell : NSPopUpButtonCell {
@private
    NSString *_realTitle;
    __weak NSToolbarItemViewer *_itemViewer;
    NSSize _cachedOutputCellSize;
    long long _state;
    signed char _showingRollover;
}
@property (nonatomic, weak) NSToolbarItemViewer *itemViewer;
@property (nonatomic) signed char showingRollover;
@property (nonatomic) long long state;
@end
