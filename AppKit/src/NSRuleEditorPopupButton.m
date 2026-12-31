// SPDX-License-Identifier: MIT
#import <AppKit/NSRuleEditor.h>
#import <objc/runtime.h>

@implementation NSRuleEditorPopupButton
+ (void)initialize { }
- (void)sizeToFit
{
    Class superclass = class_getSuperclass([self class]);
    SEL selector = @selector(sizeToFit);
    if (class_getInstanceMethod(superclass, selector) != NULL) {
        IMP imp = class_getMethodImplementation(superclass, selector);
        ((void (*)(id, SEL))imp)(self, selector);
    }
}
@end
