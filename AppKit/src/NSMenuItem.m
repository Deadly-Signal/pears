// SPDX-License-Identifier: MIT
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char PearsMenuItemRepresentedObjectKey;

@implementation NSMenuItem

- (instancetype)initWithTitle:(NSString *)title
                        action:(SEL)action
                 keyEquivalent:(NSString *)keyEquivalent
{
    self = [super init];
    if (self != nil) {
        _title = [title copy] ?: @"";
        _keyEquivalent = [keyEquivalent copy] ?: @"";
        _action = action;
        // Tahoe stores the public command modifier as bit 0x10 in this byte.
        _keyEquivalentModifierMask = 0x10;
        _miFlags.words[0] &= ~(1U << 8); // The Tahoe bit marks disabled items.
    }
    return self;
}

- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)title { _title = [title copy] ?: @""; }
- (NSString *)keyEquivalent { return _keyEquivalent; }
- (void)setKeyEquivalent:(NSString *)keyEquivalent
{
    _keyEquivalent = [keyEquivalent copy] ?: @"";
}
- (unsigned long long)keyEquivalentModifierMask
{
    return (unsigned long long)_keyEquivalentModifierMask << 16;
}
- (void)setKeyEquivalentModifierMask:(unsigned long long)mask
{
    _keyEquivalentModifierMask = (unsigned char)((mask >> 16) & 0xff);
}
- (SEL)action { return _action; }
- (void)setAction:(SEL)action { _action = action; }
- (NSInteger)tag { return _tag; }
- (void)setTag:(NSInteger)tag { _tag = tag; }
- (NSMenu *)menu { return _menu; }
- (void)setMenu:(NSMenu *)menu { _menu = menu; }
- (NSMenu *)submenu { return _submenu; }
- (void)setSubmenu:(NSMenu *)submenu { _submenu = submenu; }
- (BOOL)hasSubmenu { return _submenu != nil; }
- (id)target { return _target; }
- (void)setTarget:(id)target { _target = target; }

- (id)representedObject
{
    return objc_getAssociatedObject(self, &PearsMenuItemRepresentedObjectKey);
}

- (void)setRepresentedObject:(id)object
{
    objc_setAssociatedObject(self, &PearsMenuItemRepresentedObjectKey, object,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)isEnabled
{
    return (_miFlags.words[0] & (1U << 8)) == 0;
}

- (void)setEnabled:(BOOL)enabled
{
    if (enabled)
        _miFlags.words[0] &= ~(1U << 8);
    else
        _miFlags.words[0] |= 1U << 8;
}

@end
