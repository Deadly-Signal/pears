// SPDX-License-Identifier: MIT
#import <AppKit/NSActionCell.h>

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
    _actionControlView = view;
}
@end
