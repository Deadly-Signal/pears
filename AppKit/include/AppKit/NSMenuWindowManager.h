// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@interface NSMenuWindowManager : NSObject {
@private
    NSRect _frame;
    id _window;
    NSRect _menuItemsClipRect;
    NSRect _selectionMaterialRect;
    void *_ctx;
    void *_displayList;
    id _backingStore;
    double _backingStoreScale;
    id _selectionMaterialView;
    id _nonVibrantContentView;
    id _vibrantContentView;
    void *_nonVibrantBlendingRegion;
}
+ (instancetype)sharedMenuWindowManager;
+ (instancetype)managerForWindowID:(unsigned int)windowID;
@property NSRect frame;
@property NSRect menuItemsClipRect;
@property NSRect selectionMaterialRect;
@property (nonatomic, readonly) unsigned int windowID;
- (void)orderFront;
- (void)orderOut;
- (void)invalidate;
- (void)flush;
@end
