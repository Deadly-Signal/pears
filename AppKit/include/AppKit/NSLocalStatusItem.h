// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSStatusItem.h>
@interface NSLocalStatusItem : NSStatusItem {
@private
    id _cgsItem;
    long long _dragState, _lastDragOperation;
    NSPoint _lastDragPoint;
    struct { unsigned int isDragging:1, isDraggedOutOfBar:1, customDragDestination:1, customDragDestinationWantsSpaceInBar:1, isCreationDrag:1, sawMoveEvent:1, draggedLongEnoughToAllowRemoval:1, dragSetSomeOverrideCursor:1; } _localStatusFlags;
    signed char _unclippedInMenuBar;
}
@property signed char unclippedInMenuBar;
@property signed char editMode;
- (id)_initWithStatusBar:(id)bar length:(double)length priority:(long long)priority systemInsertOrder:(long long)order activeItem:(id)item;
- (void)_setVisible:(signed char)visible temporary:(signed char)temporary;
- (void)_uninstall;
@end
