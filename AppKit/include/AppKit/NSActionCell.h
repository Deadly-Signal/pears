// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCell.h>

@interface NSActionCell : NSCell {
@protected
    long long _tag;
    SEL _action;
    // Tahoe stores the target in an ordinary object slot and applies the
    // weak-target compatibility policy in setTarget:/target:.
    id _target;
    // NSCell already exposes an inherited _controlView; keep Tahoe's subclass
    // slot at the same offset under a distinct source-level name.
    id _actionControlView;
}
- (id)target;
- (void)setTarget:(id)target;
- (SEL)action;
- (void)setAction:(SEL)action;
- (long long)tag;
- (void)setTag:(long long)tag;
- (id)controlView;
- (void)setControlView:(id)view;
- (BOOL)sendAction;
@end
