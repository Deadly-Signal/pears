// SPDX-License-Identifier: MIT
#import <AppKit/NSActionCell.h>
#import <AppKit/NSControl.h>

@implementation NSActionCell
- (id)target { return _target; }
- (void)setTarget:(id)value { _target = value; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)value { _action = value; }
- (long long)tag { return _tag; }
- (void)setTag:(long long)value { _tag = value; }
- (id)controlView { return _actionControlView; }
- (void)setControlView:(id)view
{
    // Tahoe accepts only controls here; a non-control clears the association.
    _actionControlView = [view isKindOfClass:[NSControl class]] ? view : nil;
}
@end
