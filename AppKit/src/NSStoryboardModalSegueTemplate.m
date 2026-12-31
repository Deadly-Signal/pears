// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <objc/message.h>

@implementation NSStoryboardModalSegueTemplate
- (id)newDefaultPerformHandlerForSegue:(id)segue
{
    NSStoryboardSegue *storyboardSegue = (NSStoryboardSegue *)segue;
    id source = storyboardSegue.sourceController;
    id destination = storyboardSegue.destinationController;
    return ^{ SEL selector = sel_registerName("presentViewController:asPopover:");
        if ([source respondsToSelector:selector])
            ((void (*)(id, SEL, id, BOOL))objc_msgSend)(source, selector, destination, NO); };
}
@end
