// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <AppKit/NSViewController.h>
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
{ return _segueClassName.length ? NSClassFromString(_segueClassName) : [NSStoryboardSegue class]; }
- (id)targetController
{
    if (_controller && [_controller respondsToSelector:@selector(view)]) return _controller;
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
    (void)segue;
    // TODO: Implement Tahoe's destination-creation selector and prepare dispatch.
    return nil;
}
- (id)newDefaultPerformHandlerForSegue:(id)segue
{
    (void)segue;
    // TODO: Implement fallback segue behavior for unknown segue subclasses.
    return nil;
}
- (void)perform:(id)sender
{
    (void)sender;
    id destination = [self targetController];
    if (!destination) return;
    NSStoryboardSegue *segue = [self segueWithDestinationViewController:destination];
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
        _identifier = [[coder decodeObjectForKey:@"NSIdentifier"] copy];
        _segueClassName = [[coder decodeObjectForKey:@"NSSegueClassName"] copy];
        _storyboard = [coder decodeObjectForKey:@"NSStoryboard"];
        _controller = [coder decodeObjectForKey:@"NSController"];
        _destinationControllerIdentifier = [[coder decodeObjectForKey:@"NSDestinationControllerIdentifier"] copy];
        _performOnViewLoad = [coder decodeBoolForKey:@"NSPerformOnViewLoad"];
        _destinationControllerCreationSelectorName = [[coder decodeObjectForKey:@"NSDestinationControllerCreationSelectorName"] copy];
    }
    return self;
}
@end
