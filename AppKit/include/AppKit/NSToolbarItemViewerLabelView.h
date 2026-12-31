// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSControl.h>
#import <AppKit/NSToolbar.h>

@interface _NSToolbarItemViewerLabelView : NSControl {
@private
    __weak NSToolbarItem *_item;
    long long _state;
    signed char _showingRollover;
}
@property (nonatomic, weak) NSToolbarItem *item;
@property (nonatomic) long long state;
@property (nonatomic) signed char showingRollover;
- (instancetype)initWithFrame:(NSRect)frame text:(NSString *)text;
@end
