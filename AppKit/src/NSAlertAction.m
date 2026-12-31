// SPDX-License-Identifier: MIT
#import <AppKit/NSAlertAction.h>
#import <AppKit/NSButton.h>
#import <objc/runtime.h>

static char NSAlertActionButtonOwnerKey;

@interface NSAlertAction ()
- (void)_fireOffButton:(id)sender;
@end

@implementation NSAlertAction

+ (instancetype)actionWithTitle:(NSString *)title style:(long long)style handler:(id)handler
{
    NSAlertAction *action = [[self alloc] init];
    action.title = title;
    action.style = style;
    action.handler = handler;
    return action;
}

+ (void)_validateTitle:(NSString *)title style:(long long)style
{
    // Keep validation non-throwing for this minimal Foundation host. The
    // factory normalizes unsupported style values in -setStyle:.
    (void)title;
    (void)style;
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _enabled = YES;
    }
    return self;
}

- (id)copyWithZone:(NSZone *)zone
{
    NSAlertAction *copy = [[[self class] allocWithZone:zone] init];
    copy.title = self.title;
    copy.style = self.style;
    copy.handler = self.handler;
    copy.enabled = self.enabled;
    copy.keyEquivalent = self.keyEquivalent;
    copy.keyEquivalentModifierMask = self.keyEquivalentModifierMask;
    return copy;
}

- (void)_configureButton:(NSButton *)button
{
    if (button == nil)
        return;
    button.title = self.title ?: @"";
    button.enabled = self.enabled;
    // NSAlert owns dismissal and response delivery. Replacing its target here
    // leaves the panel open and causes controller completion to fire twice.
    if (self.keyEquivalent != nil) {
        button.keyEquivalent = self.keyEquivalent;
        button.keyEquivalentModifierMask = self.keyEquivalentModifierMask;
    }
    objc_setAssociatedObject(button, &NSAlertActionButtonOwnerKey, self,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)_fireOffButton:(id)sender { (void)sender; [self _fireOffAction]; }

- (signed char)_fireOffAction
{
    if (!self.enabled)
        return NO;
    id handler = self.handler;
    if (handler != nil)
        ((void (^)(NSAlertAction *))handler)(self);
    return YES;
}

- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value { _title = [value copy]; }
- (long long)style { return _style; }
- (void)setStyle:(long long)value { _style = value >= 0 && value <= 2 ? value : 0; }
- (id)handler { return _handler; }
- (void)setHandler:(id)value { _handler = [value copy]; }
- (signed char)isEnabled { return _enabled; }
- (void)setEnabled:(signed char)value { _enabled = value != 0; }
- (NSString *)keyEquivalent { return _keyEquivalent; }
- (void)setKeyEquivalent:(NSString *)value { _keyEquivalent = [value copy]; }
- (unsigned long long)keyEquivalentModifierMask { return _keyEquivalentModifierMask; }
- (void)setKeyEquivalentModifierMask:(unsigned long long)value { _keyEquivalentModifierMask = value; }

- (NSString *)description
{
    return [NSString stringWithFormat:@"<NSAlertAction: %p title=%@ style=%lld enabled=%d>",
            self, self.title, self.style, self.enabled];
}

@end
