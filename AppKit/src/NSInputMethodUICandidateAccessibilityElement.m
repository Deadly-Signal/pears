// SPDX-License-Identifier: MIT
#import <AppKit/NSInputMethodUICandidateAccessibilityElement.h>
#import <AppKit/NSTouchBarInputMethodCandidate.h>
#import <objc/message.h>
#import <objc/runtime.h>

@implementation NSInputMethodUICandidateAccessibilityElement
- (instancetype)initWithCandidate:(id)candidate frame:(CGRect)frame
{
    self = [super init];
    if (self) { _candidate = candidate; _frame = frame; }
    return self;
}
- (id)candidate { return _candidate; }
- (void)setCandidate:(id)value { _candidate = value; }
- (CGRect)frame { return _frame; }
- (void)setFrame:(CGRect)value { _frame = value; }
- (id)target { return _target; }
- (void)setTarget:(id)value { _target = value; }
- (id)accessibilityDescription { return self.accessibilityLabel; }
- (CGRect)accessibilityFrame { return _frame; }
- (CGRect)accessibilityFrameInParentSpace { return _frame; }
- (id)accessibilityHitTest:(CGPoint)point { return CGRectContainsPoint(_frame, point) ? self : nil; }
- (id)accessibilityLabel
{
    for (NSString *name in @[@"string", @"title", @"text"])
        if ([_candidate respondsToSelector:NSSelectorFromString(name)])
            return ((id (*)(id, SEL))objc_msgSend)(_candidate, NSSelectorFromString(name));
    return @"";
}
- (id)accessibilityParent { return _target; }
- (BOOL)accessibilityPerformPress
{
    SEL action = sel_registerName("selectCandidate:");
    if ([_target respondsToSelector:action]) {
        ((void (*)(id, SEL, id))objc_msgSend)(_target, action, _candidate);
        return YES;
    }
    return NO;
}
- (id)accessibilityRoleDescription { return @"candidate"; }
- (id)accessibilityTitle { return self.accessibilityLabel; }
- (id)accessibilityValueDescription { return self.accessibilityLabel; }
@end
