// SPDX-License-Identifier: MIT
#import <AppKit/NSViewController.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>

@interface PearsLifecycleSegue : NSObject
@property (nonatomic) NSUInteger performCount;
- (void)perform;
@end
@implementation PearsLifecycleSegue
- (void)perform { ++_performCount; }
@end

@interface PearsLifecycleStoryboard : NSObject
@property (nonatomic, strong) PearsLifecycleSegue *segue;
- (id)segueWithIdentifier:(NSString *)identifier sender:(id)sender
                performer:(id)performer;
@end
@implementation PearsLifecycleStoryboard
- (id)segueWithIdentifier:(NSString *)identifier sender:(id)sender
                performer:(id)performer
{
    (void)sender;
    (void)performer;
    return [identifier isEqualToString:@"open"] ? self.segue : nil;
}
@end

@interface LifecycleController : NSViewController {
    NSUInteger _willAppearCount;
    NSUInteger _didAppearCount;
    NSUInteger _willDisappearCount;
    NSUInteger _didDisappearCount;
    PearsLifecycleStoryboard *_storyboardForTest;
}
@property (nonatomic, readonly) NSUInteger willAppearCount;
@property (nonatomic, readonly) NSUInteger didAppearCount;
@property (nonatomic, readonly) NSUInteger willDisappearCount;
@property (nonatomic, readonly) NSUInteger didDisappearCount;
- (void)setStoryboardForTest:(PearsLifecycleStoryboard *)storyboard;
@end

@implementation LifecycleController
- (void)viewWillAppear { ++_willAppearCount; }
- (void)viewDidAppear { ++_didAppearCount; }
- (void)viewWillDisappear { ++_willDisappearCount; }
- (void)viewDidDisappear { ++_didDisappearCount; }
- (NSUInteger)willAppearCount { return _willAppearCount; }
- (NSUInteger)didAppearCount { return _didAppearCount; }
- (NSUInteger)willDisappearCount { return _willDisappearCount; }
- (NSUInteger)didDisappearCount { return _didDisappearCount; }
- (NSStoryboard *)storyboard { return (NSStoryboard *)_storyboardForTest; }
- (void)setStoryboardForTest:(PearsLifecycleStoryboard *)storyboard
{
    _storyboardForTest = storyboard;
}
@end

int main(void)
{
    LifecycleController *parent = [LifecycleController new];
    LifecycleController *from = [LifecycleController new];
    LifecycleController *to = [LifecycleController new];
    NSView *container = [[NSView alloc] initWithFrame:NSZeroRect];
    from.view = [[NSView alloc] initWithFrame:NSZeroRect];
    to.view = [[NSView alloc] initWithFrame:NSZeroRect];
    [container addSubview:from.view];
    [parent addChildViewController:from];
    [parent addChildViewController:to];
    [parent transitionFromViewController:from toViewController:to
                                 options:0 completionHandler:nil];
    if (from.view.superview != nil || to.view.superview != container ||
        from.willDisappearCount != 1 || from.didDisappearCount != 1 ||
        to.willAppearCount != 1 || to.didAppearCount != 1)
        return 1;

    id represented = [NSObject new];
    parent.representedObject = represented;
    parent.title = @"Lifecycle";
    parent.preferredContentSize = NSMakeSize(320.0, 240.0);
    if (parent.representedObject != represented ||
        ![parent.title isEqualToString:@"Lifecycle"] ||
        parent.preferredContentSize.width != 320.0)
        return 2;
    PearsLifecycleStoryboard *storyboard = [PearsLifecycleStoryboard new];
    storyboard.segue = [PearsLifecycleSegue new];
    [parent setStoryboardForTest:storyboard];
    [parent performSegueWithIdentifier:@"open" sender:nil];
    if (storyboard.segue.performCount != 1)
        return 3;
    return 0;
}
