// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <objc/message.h>

@implementation NSStoryboardSheetSegueTemplate
- (id)newDefaultPerformHandlerForSegue:(id)segue
{
    NSStoryboardSegue *storyboardSegue = (NSStoryboardSegue *)segue;
    id source = storyboardSegue.sourceController;
    id destination = storyboardSegue.destinationController;
    return ^{ SEL selector = sel_registerName("presentViewControllerAsSheet:");
        if ([source respondsToSelector:selector])
            ((void (*)(id, SEL, id))objc_msgSend)(source, selector, destination); };
}
@end
