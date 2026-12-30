// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTableView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>

@class NSTableColumn;
@class NSButtonCell;
@class NSOutlineButtonCell;
@class NSMapTable;
@class NSMutableArray;
@class NSMutableSet;
@class _NSOVRowEntry;

FOUNDATION_EXPORT NSNotificationName const NSOutlineViewItemDidExpandNotification;
FOUNDATION_EXPORT NSNotificationName const NSOutlineViewItemDidCollapseNotification;
FOUNDATION_EXPORT NSNotificationName const NSOutlineViewItemWillExpandNotification;
FOUNDATION_EXPORT NSNotificationName const NSOutlineViewItemWillCollapseNotification;

@interface NSOutlineView : NSTableView {
@private
    long long _numberOfRows;
    _NSOVRowEntry *_rowEntryTree;
    NSMapTable *_itemToEntryMap;
    struct __CFArray *_rowEntryArray;
    long long _firstRowIndexDrawn;
    id _autoExpandTimerItem;
    NSTableColumn *_outlineTableColumn;
    signed char _initedRows;
    signed char _indentationMarkerInCell;
    long long _indentationPerLevel;
    NSButtonCell *_outlineCell;
    NSRect _trackingOutlineFrame;
    id _expandingItem;
    NSMutableArray *_draggedItems;
    long long *_indentArray;
    long long _indentArraySize;
    long long _originalOutlineColumnWidth;
    NSMutableSet *_expandSet;
    NSMutableSet *_expandSetToExpandItemsInto;
    NSButtonCell *_trackingOutlineCell;
    long long _trackingRow;
    NSMutableArray *_autoExpandedItems;
    NSPoint _lastHoverPoint;
    unsigned long long _lastDragOperation;
    id _outlineCellTrackingAreaItem;
    NSOutlineButtonCell *_textOutlineCell;
    id _itemBeingMade;
    struct {
        unsigned int allowAutomaticAnimations : 1;
        unsigned int animateExpandAndCollapse : 1;
        unsigned int autoSaveExpandItems : 1;
        unsigned int autoresizesOutlineColumn : 1;
        unsigned int dataSourceInternalRespondsTo_draggedImageMovedTo : 1;
        unsigned int dataSourceInternalRespondsTo_draggingEndedAt : 1;
        unsigned int dataSourceRespondsTo_objectValueByItem : 1;
        unsigned int dataSourceRespondsTo_childOfItem : 1;
        unsigned int dataSourceRespondsTo_isItemExpandable : 1;
        unsigned int dataSourceRespondsTo_numberOfChildrenOfItem : 1;
        unsigned int delayRowEntryFreeDisabled : 1;
        unsigned int delegatePrivateRespondsTo_autoExpandItem : 1;
        unsigned int delegateRespondsTo_selectionShouldChangeInOutlineView : 1;
        unsigned int delegatePrivateRespondsTo_shouldAutoExpandItem : 1;
        unsigned int delegateRespondsTo_shouldCollapseItem : 1;
        unsigned int delegateRespondsTo_shouldEditTableColumn : 1;
        unsigned int delegateRespondsTo_shouldExpandItem : 1;
        unsigned int delegateRespondsTo_shouldSelectItem : 1;
        unsigned int delegateRespondsTo_shouldReselectItem : 1;
        unsigned int delegateRespondsTo_didReselectItem : 1;
        unsigned int delegateRespondsTo_shouldSelectTableColumn : 1;
        unsigned int delegateRespondsTo_shouldShowOutlineCellForItem : 1;
        unsigned int delegateRespondsTo_tintConfigurationForItem : 1;
        unsigned int delegatePrivateRespondsTo_tintColorForItem : 1;
        unsigned int delegateRespondsTo_willDisplayCell : 1;
        unsigned int delegateRespondsTo_willDisplayOutlineCell : 1;
        unsigned int dontRedisplayOnFrameChange : 1;
        unsigned int enableExpandNotifications : 1;
        unsigned int isSpringLoadingFlashing : 1;
        unsigned int numberOfRowsDataExpandEntered : 1;
        unsigned int reloadingData : 1;
        unsigned int selectionAdjustmentDisabled : 1;
        unsigned int sourceListIndentationMode : 2;
        unsigned int stronglyReferencesItems : 1;
        unsigned int subclassOverrides_collapseItem_collapseChildren : 1;
        unsigned int subclassOverrides_expandItem_expandChildren : 1;
        unsigned int subclassOverrides_frameOfOutlineCellAtRow : 1;
        unsigned int subclassOverrides_rowForItem : 1;
        unsigned int isBatchExpanding : 1;
    } _ovFlags;
}

@property (nonatomic) NSTableColumn *outlineTableColumn;
@property (nonatomic) double indentationPerLevel;
@property (nonatomic) BOOL indentationMarkerFollowsCell;
@property (nonatomic) BOOL autoresizesOutlineColumn;
@property (nonatomic) BOOL autosaveExpandedItems;
@property (nonatomic) BOOL stronglyReferencesItems;

- (long long)rowForItem:(id)item;
- (id)itemAtRow:(long long)row;
- (id)parentForItem:(id)item;
- (BOOL)isItemExpanded:(id)item;
- (BOOL)isExpandable:(id)item;
- (long long)numberOfChildrenOfItem:(id)item;
- (id)child:(long long)index ofItem:(id)item;
- (long long)childIndexForItem:(id)item;
- (long long)levelForItem:(id)item;
- (long long)levelForRow:(long long)row;
- (void)expandItem:(id)item;
- (void)collapseItem:(id)item;
- (void)expandItem:(id)item expandChildren:(BOOL)expandChildren;
- (void)collapseItem:(id)item collapseChildren:(BOOL)collapseChildren;
- (void)setDropItem:(id)item dropChildIndex:(long long)index;
@end
