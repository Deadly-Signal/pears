// SPDX-License-Identifier: MIT
#import <AppKit/NSConstraintBasedLayoutHostingView.h>
#import <objc/message.h>
@implementation _NSConstraintBasedLayoutHostingView
- (instancetype)initWithHostedView:(NSView *)view {
    if ((self = [super initWithFrame:NSZeroRect])) self.hostedView = view;
    return self;
}
- (void)setHostedView:(NSView *)view {
    if (_hostedView == view) return;
    [_hostedView removeFromSuperview];
    _hostedView = view;
    if (view) {
        SEL selector = @selector(setTranslatesAutoresizingMaskIntoConstraints:);
        if ([view respondsToSelector:selector])
            ((void (*)(id, SEL, BOOL))objc_msgSend)(view, selector, NO);
        [self addSubview:view];
    }
    [self invalidateIntrinsicContentSize];
}
- (NSSize)sizeThatFits:(NSSize)size { return _hostedView ? [_hostedView fittingSize] : NSZeroSize; }
- (void)sizeToFit { self.frame = (NSRect){self.frame.origin, [self sizeThatFits:self.frame.size]}; }
@end
