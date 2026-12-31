// SPDX-License-Identifier: MIT
#import <AppKit/NSActionCell.h>
#import <AppKit/NSControl.h>
#import <objc/runtime.h>

static char NSActionCellWeakTargetKey;
static char NSActionCellAlternateTitleKey;
static char NSActionCellAlternateImageKey;

@interface NSCell (PearsActionCellCopy)
- (id)copyWithZone:(NSZone *)zone;
@end

@interface NSActionCellWeakTarget : NSObject
@property (nonatomic, weak) id value;
@end

@implementation NSActionCellWeakTarget
@end

static BOOL NSActionCellUsesWeakTargets(void)
{
    // Tahoe's default policy is weak targets. Keep that policy explicit here;
    // the reference's linked-on-or-after configuration switch is unavailable
    // to this clean-room implementation.
    return YES;
}

@implementation NSActionCell
- (id)target
{
    if (NSActionCellUsesWeakTargets()) {
        NSActionCellWeakTarget *storage =
            objc_getAssociatedObject(self, &NSActionCellWeakTargetKey);
        return storage.value;
    }
    return _target;
}

- (void)setTarget:(id)value
{
    if (NSActionCellUsesWeakTargets()) {
        NSActionCellWeakTarget *storage = value == nil ? nil : [[NSActionCellWeakTarget alloc] init];
        storage.value = value;
        objc_setAssociatedObject(self, &NSActionCellWeakTargetKey, storage,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        _target = nil;
        return;
    }
    _target = value;
}
- (SEL)action { return _action; }
- (void)setAction:(SEL)value { _action = value; }
- (long long)tag { return _tag; }
- (void)setTag:(long long)value { _tag = value; }
- (NSString *)alternateTitle
{
    return objc_getAssociatedObject(self, &NSActionCellAlternateTitleKey) ?: @"";
}
- (void)setAlternateTitle:(NSString *)value
{
    objc_setAssociatedObject(self, &NSActionCellAlternateTitleKey, [value copy],
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (id)alternateImage { return objc_getAssociatedObject(self, &NSActionCellAlternateImageKey); }
- (void)setAlternateImage:(id)value
{
    objc_setAssociatedObject(self, &NSActionCellAlternateImageKey, value,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (id)copyWithZone:(NSZone *)zone
{
    NSActionCell *copy = [super copyWithZone:zone];
    if (copy != nil) {
        copy->_tag = _tag;
        copy->_action = _action;
        [copy setTarget:self.target];
        copy.alternateTitle = self.alternateTitle;
        copy.alternateImage = self.alternateImage;
    }
    return copy;
}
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
