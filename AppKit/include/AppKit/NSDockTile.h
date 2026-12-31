// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSView;

@interface NSDockTile : NSObject {
@private
    __weak id _owner;
    void *_dockContextRef;
    NSView *_contentView;
    NSView *_frameView;
    NSView *_backstopView;
    NSString *_badgeLabel;
    struct { unsigned int showsAppBadge:1; unsigned int reserved:31; } _dFlags;
    NSSize _dockTileSize;
    id _miniViewController;
    signed char _usesIconServices;
}
- (instancetype)initWithOwner:(id)owner;
@property (readonly, weak) id owner;
@property (readonly) NSSize size;
@property (retain) NSView *contentView;
@property signed char showsApplicationBadge;
@property (copy) NSString *badgeLabel;
- (void)display;
@end
