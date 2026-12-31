// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <AppKit/NSViewController.h>
#import <objc/message.h>

@implementation NSStoryboardEmbedSegueTemplate
- (NSView *)containerView { return _containerView; }
- (void)setContainerView:(NSView *)value { _containerView = value; }
- (void)encodeWithCoder:(id)coder
{ [super encodeWithCoder:coder]; [coder encodeObject:_containerView forKey:@"NSContainerView"]; }
- (instancetype)initWithCoder:(id)coder
{ self = [super initWithCoder:coder]; if (self) _containerView = [coder decodeObjectForKey:@"NSContainerView"]; return self; }
- (id)newDefaultPerformHandlerForSegue:(id)segue
{
    NSView *container = _containerView;
    NSStoryboardSegue *storyboardSegue = (NSStoryboardSegue *)segue;
    id destination = storyboardSegue.destinationController;
    return ^{ NSView *view = [destination respondsToSelector:@selector(view)] ? [(NSViewController *)destination view] : nil;
        if (container && view) [container addSubview:view]; };
}
@end
