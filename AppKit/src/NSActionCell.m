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
    // Keep the subclass slot and NSCell's inherited slot in lockstep. Tahoe's
    // setter validates the incoming object before storing it; forwarding the
    // unvalidated argument to super would let the two views disagree.
    NSControl *control = [view isKindOfClass:[NSControl class]] ? view : nil;
    _actionControlView = control;
    [super setControlView:control];
}

- (BOOL)sendAction
{
    NSControl *control = [self controlView];
    SEL action = [self action];
    id target = [self target];

    // A cell with no explicit target uses its owning control's target/action
    // routing. Keep an explicit cell action authoritative when present.
    if (control == nil || action == NULL)
        return NO;
    if (target == nil)
        target = [control target];
    return [control sendAction:action to:target];
}
@end
