// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <AppKit/NSViewController.h>
#import <objc/message.h>

@implementation NSStoryboardShowSegueTemplate
- (NSString *)uniqueControllerIdentifier { return _uniqueControllerIdentifier; }
- (void)encodeWithCoder:(id)coder
{ [super encodeWithCoder:coder]; [coder encodeObject:_uniqueControllerIdentifier forKey:@"NSUniqueControllerIdentifier"]; }
- (instancetype)initWithCoder:(id)coder
{ self = [super initWithCoder:coder]; if (self) _uniqueControllerIdentifier = [[coder decodeObjectForKey:@"NSUniqueControllerIdentifier"] copy]; return self; }
- (id)newDefaultPerformHandlerForSegue:(id)segue
{
    NSStoryboardSegue *storyboardSegue = (NSStoryboardSegue *)segue;
    id source = storyboardSegue.sourceController;
    id destination = storyboardSegue.destinationController;
    return ^{ SEL selector = @selector(showViewController:sender:);
        if ([source respondsToSelector:selector])
            ((void (*)(id, SEL, id, id))objc_msgSend)(source, selector, destination, nil); };
}
@end
