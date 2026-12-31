// SPDX-License-Identifier: MIT
#import <AppKit/NSFunctionRowBackgroundBlurView.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>

@implementation NSFunctionRowBackgroundBlurView
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) { _blurRadius = 10.0; self.wantsLayer = YES; }
    return self;
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self initWithFrame:NSZeroRect];
    if (self && [coder containsValueForKey:@"blurRadius"])
        self.blurRadius = [coder decodeDoubleForKey:@"blurRadius"];
    return self;
}
- (CGFloat)blurRadius { return _blurRadius; }
- (void)setBlurRadius:(CGFloat)radius
{
    if (!isfinite(radius) || radius < 0.0 || radius == _blurRadius) return;
    _blurRadius = radius;
    if ([_backdrop respondsToSelector:@selector(setValue:forKey:)])
        [_backdrop setValue:@(radius) forKey:@"blurRadius"];
    [self setNeedsDisplay:YES];
}
+ (id)defaultAnimationForKey:(NSString *)key { (void)key; return nil; }
- (Class)_animatorClass { return Nil; }
- (id)makeBackingLayer
{
    Class layerClass = NSClassFromString(@"CALayer");
    if (!layerClass || ![layerClass respondsToSelector:sel_registerName("layer")]) return nil;
    // TODO: Substitute the private backdrop/container layers when exported.
    return ((id (*)(id, SEL))objc_msgSend)(layerClass, sel_registerName("layer"));
}
- (void)setLayer:(CALayer *)layer { [super setLayer:layer]; _container = layer; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeDouble:_blurRadius forKey:@"blurRadius"]; }
- (void)dealloc { _backdrop = nil; _container = nil; }
@end
