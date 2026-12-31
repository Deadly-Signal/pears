// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTableView.h>

@class NSBrowser;
@class NSBrowserColumnViewController;

@interface NSBrowserTableView : NSTableView {
@private
    NSBrowserColumnViewController *_columnController;
    unsigned int _shouldSuppressDropHighlight : 1;
    unsigned int _isColumnControllerRetained : 1;
    unsigned int _usePrimaryColorForSelection : 1;
}
@property (readonly) NSBrowser *browser;
@property (readonly) long long columnIndex;
@property (nonatomic) NSBrowserColumnViewController *columnController;
- (void)setShouldSuppressDropHighlight:(signed char)highlight;
- (signed char)shouldSuppressDropHighlight;
- (void)_selectRowsFromArrowKey:(unsigned short)key withEvent:(id)event;
- (void)_ivar_setClickedRow:(long long)row clickedColumn:(long long)column;
- (void)_setUsePrimaryColorForSelection:(signed char)selection;
- (signed char)selectionShouldUsePrimaryColor;
- (signed char)_supportsVariableHeightRows;
- (signed char)_onlyDragOnContent;
- (signed char)_performTypeSelect:(id)select;
- (signed char)_sendShouldTrackCell:(id)cell forTableColumn:(id)column row:(long long)row;
@end
