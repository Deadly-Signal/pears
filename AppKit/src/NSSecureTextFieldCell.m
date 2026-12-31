// SPDX-License-Identifier: MIT
#import <AppKit/NSSecureTextFieldCell.h>
#import <AppKit/NSControl.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <AppKit/NSGraphics.h>
#import <objc/runtime.h>

static char PearsSecureCellBulletKey;
static char PearsSecureCellModeKey;

@implementation NSSecureTextFieldCell

- (BOOL)echosBullets { return _echosBullets != 0; }
- (void)setEchosBullets:(BOOL)value
{
    _echosBullets = value;
    [self.controlView setNeedsDisplay:YES];
}
- (unsigned short)_bulletCharacter
{
    NSNumber *value = objc_getAssociatedObject([NSSecureTextFieldCell class],
                                                &PearsSecureCellBulletKey);
    return value == nil ? 0x2022 : (unsigned short)value.unsignedIntValue;
}
- (void)_setBulletCharacter:(unsigned short)value
{
    objc_setAssociatedObject([NSSecureTextFieldCell class], &PearsSecureCellBulletKey,
        @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self.controlView setNeedsDisplay:YES];
}
- (NSString *)stringValue
{
    NSString *value = [super stringValue] ?: @"";
    if (!_echosBullets || value.length == 0)
        return value;
    unichar character = [self _bulletCharacter];
    if (character == 0)
        character = 0x2022;
    NSMutableString *masked = [NSMutableString stringWithCapacity:value.length];
    for (NSUInteger index = 0; index < value.length; index++)
        [masked appendFormat:@"%C", character];
    return masked;
}
- (void)drawWithFrame:(NSRect)frame inView:(id)view
{
    if (!_echosBullets) {
        [super drawWithFrame:frame inView:view];
        return;
    }
    id original = [super objectValue];
    NSString *masked = [self stringValue];
    [super setObjectValue:masked];
    [super drawWithFrame:frame inView:view];
    [super setObjectValue:original];
}
- (NSArray *)writablePasteboardTypes { return @[]; }
- (BOOL)writeToPasteboard:(id)pasteboard type:(id)type
{
    (void)pasteboard;
    (void)type;
    return NO;
}
- (id)accessibilityValueAttribute { return [self stringValue]; }
- (id)accessibilitySubrole { return @"AXSecureTextField"; }
- (BOOL)isKernelSecureMode
{
    return [objc_getAssociatedObject(self, &PearsSecureCellModeKey) boolValue];
}
- (void)setKernelSecureMode:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsSecureCellModeKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSData *)passwordSessionValue
{
    // TODO: Return the OS-issued password-session token once the secure-input
    // service ABI is available; never synthesize a token locally.
    return nil;
}
- (NSInteger)_textEntryMode { return self.isKernelSecureMode ? 1 : 0; }
- (BOOL)validatePasswordSessionValue:(id)value
{
    (void)value;
    // TODO: Validate OS-issued opaque tokens through the secure-input service
    // once its ABI is available.
    return NO;
}
@end
