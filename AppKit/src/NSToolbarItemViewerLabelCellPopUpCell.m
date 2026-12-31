// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarItemViewerLabelCellPopUpCell.h>

@implementation _NSToolbarItemViewerLabelCellPopUpCell
- (instancetype)initTextCell:(NSString *)string pullsDown:(signed char)pullsDown {
    return [super initTextCell:string pullsDown:pullsDown];
}
- (NSToolbarItemViewer *)itemViewer { return _itemViewer; }
- (void)setItemViewer:(NSToolbarItemViewer *)viewer { _itemViewer = viewer; }
- (signed char)showingRollover { return _showingRollover; }
- (void)setShowingRollover:(signed char)value { _showingRollover = value != 0; }
- (long long)state { return _state; }
- (void)setState:(long long)value { _state = value; }
- (void)setTitle:(NSString *)title { _realTitle = [title copy]; [super setTitle:_realTitle ?: @""]; }
- (NSString *)title { return _realTitle ?: [super title]; }
@end
