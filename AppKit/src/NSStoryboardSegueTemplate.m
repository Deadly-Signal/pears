// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSView.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

@implementation NSStoryboardSegueTemplate
- (NSString *)identifier { return _identifier; }
- (NSString *)destinationControllerIdentifier { return _destinationControllerIdentifier; }
- (NSString *)destinationControllerCreationSelectorName { return _destinationControllerCreationSelectorName; }
- (NSStoryboard *)storyboard { return _storyboard; }
- (void)setStoryboard:(NSStoryboard *)value { _storyboard = value; }
- (id)controller { return _controller; }
- (void)setController:(id)value { _controller = value; }
- (signed char)performOnViewLoad { return _performOnViewLoad; }
- (void)setPerformOnViewLoad:(signed char)value { _performOnViewLoad = value; }
- (Class)effectiveSegueClass
{
    if (![_segueClassName isKindOfClass:[NSString class]] ||
        _segueClassName.length == 0)
        return [NSStoryboardSegue class];
    Class cls = NSClassFromString(_segueClassName);
    return cls != Nil && [cls isSubclassOfClass:[NSStoryboardSegue class]]
        ? cls : [NSStoryboardSegue class];
}
- (id)targetController
{
    if (_destinationControllerCreationSelectorName.length != 0 && _controller != nil) {
        SEL selector = NSSelectorFromString(_destinationControllerCreationSelectorName);
        if ([_controller respondsToSelector:selector]) {
            id created;
            if (method_getNumberOfArguments(class_getInstanceMethod([_controller class],
                                                                    selector)) >= 3)
                created = ((id (*)(id, SEL, id))objc_msgSend)(_controller, selector, self);
            else
                created = ((id (*)(id, SEL))objc_msgSend)(_controller, selector);
            if (created != nil)
                return created;
        }
    }
    return [_storyboard instantiateControllerWithIdentifier:_destinationControllerIdentifier];
}
- (id)segueWithDestinationViewController:(id)destination
{
    Class cls = [self effectiveSegueClass];
    if (cls == Nil || ![cls instancesRespondToSelector:@selector(initWithIdentifier:source:destination:)])
        cls = [NSStoryboardSegue class];
    return [[cls alloc] initWithIdentifier:_identifier source:_controller destination:destination];
}
- (id)newDefaultPrepareHandlerForSegue:(id)segue
{
    id source = _controller;
    return [^(id ignoredSource, id ignoredSegue) {
        (void)ignoredSource;
        (void)ignoredSegue;
        SEL selector = sel_registerName("prepareForSegue:sender:");
        if ([source respondsToSelector:selector])
            ((void (*)(id, SEL, id, id))objc_msgSend)(source, selector, segue, self);
    } copy];
}
- (id)newDefaultPerformHandlerForSegue:(id)segue
{
    id source = _controller;
    id destination = [segue destinationController];
    NSString *className = NSStringFromClass([self class]);
    if ([className containsString:@"Embed"]) {
        id container = [self respondsToSelector:@selector(containerView)] ?
            ((id (*)(id, SEL))objc_msgSend)(self, sel_registerName("containerView")) : nil;
        if (container != nil && [destination respondsToSelector:@selector(view)] &&
            [container respondsToSelector:@selector(addSubview:)])
            ((void (*)(id, SEL, id))objc_msgSend)(container,
                sel_registerName("addSubview:"), [destination view]);
        return [^{} copy];
    }
    if ([className containsString:@"Popover"])
        return [^{
            SEL selector = sel_registerName("presentViewController:asPopoverRelativeToRect:ofView:preferredEdge:behavior:");
            if ([source respondsToSelector:selector])
                ((void (*)(id, SEL, id, NSRect, id, NSUInteger, NSInteger))objc_msgSend)(
                    source, selector, destination, NSZeroRect, nil, 0, 0);
        } copy];
    if ([className containsString:@"Modal"] || [className containsString:@"Sheet"])
        return [^{
            SEL selector = sel_registerName("presentViewController:asModalWindow:");
            if ([source respondsToSelector:selector])
                ((void (*)(id, SEL, id, id))objc_msgSend)(source, selector, destination, nil);
        } copy];
    // TODO: Implement transition-specific behavior for custom segue families
    // after their private presentation contracts are measured. The generic
    // showViewController path is the bounded fallback.
    return [^{
        SEL selector = sel_registerName("showViewController:sender:");
        if ([source respondsToSelector:selector])
            ((void (*)(id, SEL, id, id))objc_msgSend)(source, selector, destination, self);
    } copy];
}
- (void)perform:(id)sender
{
    id destination = [self targetController];
    if (!destination) return;
    NSStoryboardSegue *segue = [self segueWithDestinationViewController:destination];
    (void)sender;
    id prepare = [self newDefaultPrepareHandlerForSegue:segue];
    id perform = [self newDefaultPerformHandlerForSegue:segue];
    segue.prepareHandler = prepare;
    segue.performHandler = perform;
    [segue perform];
}
- (void)_perform:(id)sender { [self perform:sender]; }
- (void)encodeWithCoder:(id)coder
{
    [coder encodeObject:_identifier forKey:@"NSIdentifier"];
    [coder encodeObject:_segueClassName forKey:@"NSSegueClassName"];
    [coder encodeObject:_storyboard forKey:@"NSStoryboard"];
    [coder encodeObject:_controller forKey:@"NSController"];
    [coder encodeObject:_destinationControllerIdentifier forKey:@"NSDestinationControllerIdentifier"];
    [coder encodeBool:_performOnViewLoad forKey:@"NSPerformOnViewLoad"];
    [coder encodeObject:_destinationControllerCreationSelectorName forKey:@"NSDestinationControllerCreationSelectorName"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super init];
    if (self) {
        id value = [coder decodeObjectForKey:@"NSIdentifier"];
        if ([value isKindOfClass:[NSString class]]) _identifier = [value copy];
        value = [coder decodeObjectForKey:@"NSSegueClassName"];
        if ([value isKindOfClass:[NSString class]]) _segueClassName = [value copy];
        value = [coder decodeObjectForKey:@"NSStoryboard"];
        if ([value isKindOfClass:[NSStoryboard class]]) _storyboard = value;
        value = [coder decodeObjectForKey:@"NSController"];
        if ([value respondsToSelector:@selector(view)]) _controller = value;
        value = [coder decodeObjectForKey:@"NSDestinationControllerIdentifier"];
        if ([value isKindOfClass:[NSString class]])
            _destinationControllerIdentifier = [value copy];
        _performOnViewLoad = [coder decodeBoolForKey:@"NSPerformOnViewLoad"];
        value = [coder decodeObjectForKey:@"NSDestinationControllerCreationSelectorName"];
        if ([value isKindOfClass:[NSString class]])
            _destinationControllerCreationSelectorName = [value copy];
    }
    return self;
}
@end
