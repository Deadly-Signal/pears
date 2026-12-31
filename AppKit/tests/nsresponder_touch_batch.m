// SPDX-License-Identifier: MIT
#import <AppKit/NSResponder.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSEvent.h>

@interface TouchRecorder : NSResponder {
    NSUInteger _touchCount;
    NSUInteger _gestureCount;
}
@property (nonatomic, readonly) NSUInteger touchCount;
@property (nonatomic, readonly) NSUInteger gestureCount;
- (void)magnifyWithEvent:(NSEvent *)event;
@end

@implementation TouchRecorder
- (void)touchesBeganWithEvent:(NSEvent *)event
{
    (void)event;
    ++_touchCount;
}
- (void)magnifyWithEvent:(NSEvent *)event
{
    (void)event;
    ++_gestureCount;
}
- (NSUInteger)touchCount { return _touchCount; }
- (NSUInteger)gestureCount { return _gestureCount; }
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
    [source magnifyWithEvent:nil];
    if (target.touchCount != 2 || target.gestureCount != 1 || source.undoManager != nil)
        return 1;
    CyclicResponder *cycle = [CyclicResponder new];
    if (cycle.undoManager != nil)
        return 5;
    [cycle mouseMoved:nil];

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
