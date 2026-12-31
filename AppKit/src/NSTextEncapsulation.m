// SPDX-License-Identifier: MIT
#import <AppKit/NSTextEncapsulation.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char NSTextEncapsulationStateKey;

@implementation NSTextEncapsulation
- (NSMutableDictionary *)_state
{
    NSMutableDictionary *state = objc_getAssociatedObject(self, &NSTextEncapsulationStateKey);
    if (state == nil) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(self, &NSTextEncapsulationStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}
- (NSTextEncapsulationStyle)style { return [[self _state][@"style"] integerValue]; }
- (void)setStyle:(NSTextEncapsulationStyle)value { [self _state][@"style"] = @(value); }
- (double)scale { return [[self _state][@"scale"] doubleValue]; }
- (void)setScale:(double)value { [self _state][@"scale"] = @(value); }
- (double)strength { return [[self _state][@"strength"] doubleValue]; }
- (void)setStrength:(double)value { [self _state][@"strength"] = @(value); }
- (id)color { return [self _state][@"color"]; }
- (void)setColor:(id)value { if (value) [self _state][@"color"] = value; else [[self _state] removeObjectForKey:@"color"]; }
- (NSString *)plainText { return [self _state][@"plainText"]; }
- (void)setPlainText:(NSString *)value { if (value) [self _state][@"plainText"] = [value copy]; else [[self _state] removeObjectForKey:@"plainText"]; }
- (instancetype)initWithStyle:(NSTextEncapsulationStyle)style scale:(double)scale
                     strength:(double)strength color:(id)color plainText:(NSString *)plainText
{
    self = [super init];
    if (self) { self.style = style; self.scale = scale; self.strength = strength;
        self.color = color; self.plainText = plainText; }
    return self;
}
@end
