// SPDX-License-Identifier: MIT
#import <AppKit/NSContentMaskingView.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsContentMaskViewKey;

@implementation NSContentMaskingView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil)
        _contentMaskEquivalencePriority = 0.0f;
    return self;
}

- (NSView *)contentView { return content; }
- (void)setContentView:(NSView *)view
{
    if (content == view)
        return;
    [content removeFromSuperview];
    content = view;
    if (view != nil && view.superview != self)
        [self addSubview:view];
    [self setNeedsLayout:YES];
}
- (NSView *)maskView
{
    return objc_getAssociatedObject(self, &PearsContentMaskViewKey);
}
- (void)setMaskView:(NSView *)view
{
    if (view == self || view == content)
        return;
    objc_setAssociatedObject(self, &PearsContentMaskViewKey, view,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}
- (float)contentMaskEquivalencePriority { return _contentMaskEquivalencePriority; }
- (void)setContentMaskEquivalencePriority:(float)value
{
    if (!isfinite(value))
        return;
    _contentMaskEquivalencePriority = value;
    [self setNeedsLayout:YES];
}
- (void)layout
{
    [super layout];
    NSRect bounds = self.bounds;
    if (content != nil)
        content.frame = bounds;
    NSView *mask = self.maskView;
    id layer = self.layer;
    SEL setMask = NSSelectorFromString(@"setMask:");
    if (mask != nil) {
        mask.frame = bounds;
        if (self.wantsLayer && mask.wantsLayer) {
            id maskLayer = mask.layer;
            if ([layer respondsToSelector:setMask])
                ((void (*)(id, SEL, id))objc_msgSend)(layer, setMask, maskLayer);
        }
    } else if (layer != nil && [layer respondsToSelector:setMask]) {
        ((void (*)(id, SEL, id))objc_msgSend)(layer, setMask, nil);
    }
}

@end
