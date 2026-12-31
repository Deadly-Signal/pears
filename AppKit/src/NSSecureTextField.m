// SPDX-License-Identifier: MIT
#import <AppKit/NSSecureTextField.h>
#import <AppKit/NSSecureTextFieldCell.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsSecureCellClassKey;
static char PearsSecureBulletKey;

@interface NSSecureTextField (PearsSecureFieldHooks)
- (BOOL)becomeFirstResponder;
- (BOOL)resignFirstResponder;
- (id)accessibilityValueAttribute;
- (id)accessibilitySubrole;
@end

@implementation NSSecureTextField

+ (Class)cellClass
{
    Class cellClass = objc_getAssociatedObject(self, &PearsSecureCellClassKey);
    return cellClass ?: [NSSecureTextFieldCell class];
}
+ (void)setCellClass:(Class)value
{
    if (value != Nil && [value isSubclassOfClass:[NSTextFieldCell class]])
        objc_setAssociatedObject(self, &PearsSecureCellClassKey, value,
                                 OBJC_ASSOCIATION_ASSIGN);
}
+ (BOOL)allowsWritingTools { return NO; }
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        if ([self.cell class] != [[self class] cellClass])
            self.cell = [[[[self class] cellClass] alloc] initTextCell:@""];
        [self _commonSecureTextFieldInit:self];
    }
    return self;
}
- (void)_commonInit
{
    if (self.cell != nil && [self.cell respondsToSelector:
        @selector(setEchosBullets:)])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(self.cell,
            @selector(setEchosBullets:), YES);
}
- (void)_commonSecureTextFieldInit:(id)object { (void)object; [self _commonInit]; }
- (unsigned short)_bulletCharacter
{
    NSNumber *value = objc_getAssociatedObject([NSSecureTextField class],
                                                &PearsSecureBulletKey);
    return value == nil ? 0x2022 : (unsigned short)value.unsignedIntValue;
}
- (void)_setBulletCharacter:(unsigned short)value
{
    objc_setAssociatedObject([NSSecureTextField class], &PearsSecureBulletKey,
        @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (BOOL)_shouldShowIndicators { return _shouldShowIndicators != 0; }
- (void)_setShouldShowIndicators:(BOOL)value { _shouldShowIndicators = value; }
- (BOOL)becomeFirstResponder
{
    BOOL became = [super becomeFirstResponder];
    if (became && [self.cell respondsToSelector:@selector(setKernelSecureMode:)])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(self.cell,
            @selector(setKernelSecureMode:), YES);
    return became;
}
- (BOOL)resignFirstResponder
{
    BOOL resigned = [super resignFirstResponder];
    if (resigned && [self.cell respondsToSelector:@selector(setKernelSecureMode:)])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(self.cell,
            @selector(setKernelSecureMode:), NO);
    return resigned;
}
- (id)accessibilityValueAttribute { return @"••••••"; }
- (id)accessibilitySubrole { return @"AXSecureTextField"; }
@end
