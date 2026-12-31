// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarControlStripPlatter.h>
#import <objc/message.h>
#import <AppKit/NSColor.h>
#import <objc/runtime.h>
static char NSTouchBarPlatterIdentifierKey;
@implementation NSTouchBarControlStripPlatter
+ (BOOL)clipsToBounds { return YES; }
- (instancetype)initWithFrame:(NSRect)frame { if ((self = [super initWithFrame:frame])) { [self setWantsLayer:YES]; } return self; }
- (NSString *)identifier { return objc_getAssociatedObject(self, &NSTouchBarPlatterIdentifierKey); }
- (void)setIdentifier:(NSString *)value { objc_setAssociatedObject(self, &NSTouchBarPlatterIdentifierKey, [value copy], OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (double)cornerRadius { return _platterCornerRadius; }
- (void)setCornerRadius:(double)value { _platterCornerRadius = value < 0 ? 0 : value; if (self.layer != nil) { ((void (*)(id, SEL, double))objc_msgSend)((id)self.layer, @selector(setCornerRadius:), _platterCornerRadius); ((void (*)(id, SEL, BOOL))objc_msgSend)((id)self.layer, @selector(setMasksToBounds:), YES); } [self setNeedsDisplay:YES]; }
- (NSColor *)platterColor { return _platterColor; }
- (void)setPlatterColor:(NSColor *)value { _platterColor = [value copy]; [self setNeedsDisplay:YES]; }
- (BOOL)wantsUpdateLayer { return YES; }
- (void)updateLayer { if (self.layer != nil) { ((void (*)(id, SEL, double))objc_msgSend)((id)self.layer, @selector(setCornerRadius:), _platterCornerRadius); ((void (*)(id, SEL, BOOL))objc_msgSend)((id)self.layer, @selector(setMasksToBounds:), YES); } }
- (void)drawRect:(NSRect)rect {
    (void)rect;
    if (_platterColor == nil) return;
    [_platterColor setFill];
    NSRectFill(self.bounds);
}
- (void)applyLayoutAttributes:(id)attributes {
    if ([attributes respondsToSelector:@selector(cornerRadius)]) self.cornerRadius = [attributes cornerRadius];
    if ([attributes respondsToSelector:@selector(platterColor)]) self.platterColor = [attributes platterColor];
}
- (void)prepareForReuse { self.identifier = nil; self.platterColor = nil; self.cornerRadius = 0; }
@end
