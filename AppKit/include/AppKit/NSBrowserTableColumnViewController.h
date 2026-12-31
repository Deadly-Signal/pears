// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserColumnViewController.h>
#import <Foundation/NSNotification.h>
@interface _NSBrowserTableColumnViewController : NSBrowserColumnViewController {
@private
    NSMutableArray *_selectedItems;
    NSIndexSet *_selectedIndexes;
}
- (NSArray *)selectedItems;
- (NSIndexSet *)selectionIndexes;
- (void)setSelectionIndexes:(NSIndexSet *)indexes;
- (double)rowHeight;
- (void)setRowHeight:(double)height;
- (void)reloadData;
@end
