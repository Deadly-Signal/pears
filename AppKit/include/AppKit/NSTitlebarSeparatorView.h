// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>

@interface NSTitlebarSeparatorView : NSView {
@private
    NSInteger _type;
}
@property(nonatomic) NSInteger type;
- (BOOL)allowsVibrancy;
- (NSSize)intrinsicContentSize;
- (BOOL)ignoreHitTest;
- (void)updateLayer;
@end
