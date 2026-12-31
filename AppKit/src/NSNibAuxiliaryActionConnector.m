// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

@implementation NSNibAuxiliaryActionConnector
+ (NSArray *)classFallbacksForKeyedArchiver
{ return @[@"NSNibAuxiliaryActionConnector", @"NSNibConnector"]; }
- (NSString *)trigger { return _trigger; }
- (void)setTrigger:(NSString *)trigger { if (_trigger != trigger) _trigger = [trigger copy]; }
- (void)establishConnection
{
    id source = self.source, destination = self.destination;
    SEL selector = NSSelectorFromString(self.label);
    if (source && destination && selector && [destination respondsToSelector:selector] &&
        [source respondsToSelector:@selector(setTarget:)] &&
        [source respondsToSelector:@selector(setAction:)]) {
        ((void (*)(id, SEL, id))objc_msgSend)(source, @selector(setTarget:), destination);
        ((void (*)(id, SEL, SEL))objc_msgSend)(source, @selector(setAction:), selector);
    }
}
- (void)encodeWithCoder:(id)coder
{
    [super encodeWithCoder:coder];
    [coder encodeObject:_trigger forKey:@"NSTrigger"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super initWithCoder:coder];
    if (self && [coder respondsToSelector:@selector(decodeObjectForKey:)])
        _trigger = [[coder decodeObjectForKey:@"NSTrigger"] copy];
    return self;
}
@end
