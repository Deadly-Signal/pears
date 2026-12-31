// SPDX-License-Identifier: MIT
#import <AppKit/NSCarbonWindow.h>
#import <objc/message.h>

@implementation NSCarbonWindow

+ (Class)frameViewClassForStyleMask:(unsigned long long)mask
{
    (void)mask;
    return Nil;
}

- (instancetype)initWithContentRect:(NSRect)rect styleMask:(unsigned long long)mask
                            backing:(unsigned long long)backing defer:(signed char)defer
{
    self = [super initWithContentRect:rect styleMask:mask backing:backing defer:defer];
    if (self != nil)
        _windowRefIsOwned = NO;
    return self;
}

- (instancetype)initWithCarbonWindowRef:(void *)ref takingOwnership:(signed char)ownership
{
    return [self initWithCarbonWindowRef:ref takingOwnership:ownership disableOrdering:NO];
}

- (instancetype)initWithCarbonWindowRef:(void *)ref takingOwnership:(signed char)ownership
                       disableOrdering:(signed char)ordering
{
    (void)ordering;
    self = [super initWithContentRect:NSZeroRect styleMask:0 backing:NSBackingStoreBuffered defer:YES];
    if (self != nil) {
        _windowRef = ref;
        _windowRefIsOwned = ownership != 0;
    }
    return self;
}

- (void *)windowRef { return _windowRef; }
- (signed char)_hasWindowRef { return _windowRef != NULL; }
- (signed char)_managesWindowRef { return _windowRefIsOwned; }
- (unsigned int)cwFlags { return _cwFlags; }
- (void)setCwFlags:(unsigned int)value { _cwFlags = value; }
- (signed char)canBecomeKeyWindow { return YES; }
- (signed char)canBecomeMainWindow { return YES; }
- (signed char)worksWhenModal { return YES; }
- (void)setLevel:(long long)level { [super setLevel:level]; }
- (void)setStyleMask:(unsigned long long)mask
{
    struct objc_super superInfo = { self, [NSWindow class] };
    ((void (*)(struct objc_super *, SEL, unsigned long long))objc_msgSendSuper)
        (&superInfo, @selector(setStyleMask:), mask);
    // The opaque Carbon reference has no supported setter in this backend;
    // the NSWindow style mask remains authoritative until that bridge exists.
}
- (void)sendEvent:(NSEvent *)event { [super sendEvent:event]; }
- (void)sendSuperEvent:(id)event { [super sendEvent:event]; }
- (void)display { [super display]; }
- (void)becomeKeyWindow { [super makeKeyWindow]; }
- (void)resignKeyWindow { [super resignKeyWindow]; }

- (void)dealloc
{
    _windowRef = NULL;
}
@end
