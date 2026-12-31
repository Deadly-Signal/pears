// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarControlStripGrabber.h>
#import <AppKit/NSView.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSTouchBarGrabberIdentifierKey;
@implementation NSTouchBarControlStripGrabber
- (instancetype)initWithFrame:(NSRect)frame { if ((self = [super initWithFrame:frame])) { _enabled = 1; [self setWantsLayer:YES]; } return self; }
- (NSString *)identifier { return objc_getAssociatedObject(self, &NSTouchBarGrabberIdentifierKey); }
- (void)setIdentifier:(NSString *)value { objc_setAssociatedObject(self, &NSTouchBarGrabberIdentifierKey, [value copy], OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (id)target { return _target; }
- (void)setTarget:(id)value { _target = value; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)value { _action = value; }
- (long long)state { return _state; }
- (void)setState:(long long)value { _state = value; [self setNeedsDisplay:YES]; }
- (BOOL)isHighlighted { return _highlighted; }
- (void)setHighlighted:(BOOL)value { _highlighted = value; [self setNeedsDisplay:YES]; }
- (BOOL)isEnabled { return _enabled; }
- (void)setEnabled:(BOOL)value { _enabled = value; [self setNeedsDisplay:YES]; }
- (NSEdgeInsets)alignmentRectInsets { return _alignmentRectInsets; }
- (void)setAlignmentRectInsets:(NSEdgeInsets)value { _alignmentRectInsets = value; }
- (BOOL)isFlipped { return YES; }
- (BOOL)wantsLayer { return YES; }
- (BOOL)wantsUpdateLayer { return YES; }
- (void)layoutLayers {
    if (self.layer != nil)
        ((void (*)(id, SEL, NSRect))objc_msgSend)((id)self.layer,
            @selector(setFrame:), self.bounds);
}
- (void)layout { [self layoutLayers]; }
- (void)updateLayer { [self layoutLayers]; }
- (void)setLayer:(CALayer *)layer { [super setLayer:layer]; [self layoutLayers]; }
- (NSSize)intrinsicContentSize { return NSMakeSize(24, 30); }
- (void)applyLayoutAttributes:(id)attributes {
    if ([attributes respondsToSelector:@selector(isEnabled)]) self.enabled = [attributes isEnabled];
    if ([attributes respondsToSelector:@selector(state)]) self.state = [attributes state];
}
- (void)handlePress:(id)press {
    (void)press;
    if (self.enabled && self.target != nil && self.action != NULL)
        ((void (*)(id, SEL, id))objc_msgSend)(self.target, self.action, self);
}
- (void)prepareForReuse { self.highlighted = NO; self.state = 0; self.target = nil; self.action = NULL; }
@end
