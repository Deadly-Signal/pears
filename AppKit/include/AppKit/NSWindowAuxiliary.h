// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSString;
@class NSDockTile;
@class NSWindow;
@interface NSWindowAuxiliary : NSObject {
@private
    NSString *_userInterfaceItemIdentifier;
    NSDockTile *dockTile;
    unsigned int _rememberedFirstResponderState;
    id viewHierarchyLock;
    id undoManager;
    id responderLock;
    NSWindow *docWindow;
    unsigned char _auxWFlags;
}
@property(copy) NSString *userInterfaceItemIdentifier;
@property(retain) NSDockTile *dockTile;
@property(retain) id undoManager;
@property(weak) NSWindow *docWindow;
@end
