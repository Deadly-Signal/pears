// SPDX-License-Identifier: MIT
#import <AppKit/NSResponder.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSEvent.h>

@interface TouchRecorder : NSResponder {
    NSUInteger _touchCount;
}
@property (nonatomic, readonly) NSUInteger touchCount;
@end

@implementation TouchRecorder
- (void)touchesBeganWithEvent:(NSEvent *)event
{
    (void)event;
    ++_touchCount;
}
- (NSUInteger)touchCount { return _touchCount; }
@end

@interface CyclicResponder : NSResponder
@end
@implementation CyclicResponder
- (NSResponder *)nextResponder { return self; }
@end

int main(void)
{
    NSResponder *source = [NSResponder new];
    TouchRecorder *target = [TouchRecorder new];
    source.nextResponder = target;
    [source touchesBeganWithEvent:nil];
    [source _touchesBeganWithEvent:nil];
    if (target.touchCount != 2 || source.undoManager != nil)
        return 1;
    CyclicResponder *cycle = [CyclicResponder new];
    if (cycle.undoManager != nil)
        return 5;

    [source _setShouldPostEventNotifications:YES];
    if (![source _shouldPostEventNotifications])
        return 2;
    [source _setShouldPostEventNotifications:NO];
    if ([source _shouldPostEventNotifications])
        return 3;

    NSViewController *controller = [[NSViewController alloc]
        initWithNibName:nil bundle:nil];
    [controller beginAppearanceTransition:YES];
    [controller endAppearanceTransition];
    if (!controller.isViewLoaded)
        return 4;
    return 0;
}
