// SPDX-License-Identifier: MIT
#import <AppKit/NSInspectorBar.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>

static NSInspectorBarItem *PearsInspectorSeparator;
static char PearsInspectorItemViewKey;
static char PearsInspectorItemVisibleKey;

@implementation NSInspectorBarItem
+ (instancetype)separatorItem
{
    @synchronized(self) {
        if (PearsInspectorSeparator == nil)
            PearsInspectorSeparator = [[self alloc] initWithIdentifier:@"NSToolbarSeparatorItem" controller:nil];
        return PearsInspectorSeparator;
    }
}

- (instancetype)initWithIdentifier:(NSString *)identifier controller:(id)controller
{
    self = [super init];
    if (self != nil) {
        _identifier = [identifier copy];
        _controller = controller;
    }
    return self;
}

- (NSString *)identifier { return _identifier; }
- (id)controller { return _controller; }
- (NSInspectorBar *)inspectorBar { return _inspectorBar; }
- (void)_setInspectorBar:(NSInspectorBar *)bar { _inspectorBar = bar; }
- (BOOL)canBeDetached
{
    SEL selector = @selector(inspectorBarItemCanBeDetached:);
    return [_controller respondsToSelector:selector] &&
        ((BOOL (*)(id, SEL, id))objc_msgSend)(_controller, selector, self);
}
- (BOOL)detachesFirst
{
    SEL selector = @selector(inspectorBarItemDetachesFirst:);
    return [_controller respondsToSelector:selector] &&
        ((BOOL (*)(id, SEL, id))objc_msgSend)(_controller, selector, self);
}
- (BOOL)isRequired { return NO; }
- (BOOL)isVisible
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsInspectorItemVisibleKey);
    return value == nil ? YES : value.boolValue;
}
- (void)setVisible:(BOOL)visible
{
    objc_setAssociatedObject(self, &PearsInspectorItemVisibleKey, @(visible), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [_inspectorBar _update];
}

- (NSView *)view
{
    SEL viewSelector = sel_registerName("view");
    if ([_controller respondsToSelector:viewSelector])
        return ((id (*)(id, SEL))objc_msgSend)(_controller, viewSelector);
    return objc_getAssociatedObject(self, &PearsInspectorItemViewKey);
}
@end
