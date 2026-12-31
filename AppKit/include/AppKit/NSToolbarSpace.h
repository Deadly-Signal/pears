// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <AppKit/NSToolbarExtras.h>

@interface _NSToolbarSpace : NSView {
@private
    __weak NSToolbarSpaceItem *_spaceItem;
    signed char _inPalette;
    unsigned long long _controlSize;
}
@property (nonatomic, weak) NSToolbarSpaceItem *spaceItem;
@property (nonatomic) signed char inPalette;
@property (nonatomic) unsigned long long controlSize;
- (instancetype)initWithSize:(NSSize)size forSpaceItem:(NSToolbarSpaceItem *)item;
@end
