// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <AppKit/NSToolbarExtras.h>

@interface _NSToolbarFlexibleSpace : NSView {
@private
    __weak NSToolbarFlexibleSpaceItem *_spaceItem;
    signed char _inPalette;
    unsigned long long _controlSize;
}
@property (nonatomic, weak) NSToolbarFlexibleSpaceItem *spaceItem;
@property (nonatomic) signed char inPalette;
@property (nonatomic) unsigned long long controlSize;
- (instancetype)initWithSize:(NSSize)size forSpaceItem:(NSToolbarFlexibleSpaceItem *)item;
@end
