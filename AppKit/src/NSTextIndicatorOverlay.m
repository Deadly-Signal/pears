// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <AppKit/NSTextIndicatorOverlay.h>
#import <objc/runtime.h>

static char NSTextIndicatorMaskNamesKey;
@implementation NSTextIndicatorOverlay
+ (BOOL)clipsToBounds { return YES; }
+ (id)maskReferenceClassNames { return objc_getAssociatedObject(self, &NSTextIndicatorMaskNamesKey); }
+ (void)setMaskReferenceClassNames:(id)names { objc_setAssociatedObject(self, &NSTextIndicatorMaskNamesKey, [names copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSClipView *)observedClipView { return _observedClipView; }
- (void)setObservedClipView:(NSClipView *)view { _observedClipView = view; [self setNeedsLayout:YES]; }
- (NSRect)computeMaskRect
{
    // TODO: Intersect with the measured mask-provider/reference geometry.
    return _observedClipView ? [_observedClipView convertRect:[_observedClipView bounds] toView:self] : self.bounds;
}
- (void)layout { [super layout]; [self setFrame:[self computeMaskRect]]; }
- (instancetype)initWithFrame:(NSRect)frame { return [super initWithFrame:frame]; }
@end
