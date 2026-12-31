// SPDX-License-Identifier: MIT
// Focused state and value checks for writing-tools support objects.
#import <AppKit/NSWritingToolsCoordinator.h>
#import <AppKit/NSWritingToolsCoordinatorAnimationParameters.h>
#import <AppKit/NSWritingToolsCoordinatorContext.h>
#import <Foundation/NSAttributedString.h>

@interface WritingToolsFixtureDelegate : NSObject <NSWritingToolsCoordinatorDelegate>
@property (nonatomic) NSInteger lastState;
@end
@implementation WritingToolsFixtureDelegate
- (void)writingToolsCoordinator:(id)coordinator willChangeToState:(NSInteger)state
{
    (void)coordinator;
    self.lastState = state;
}
@end

int main(void)
{
    NSAttributedString *text = [[NSAttributedString alloc] initWithString:@"draft"];
    NSWritingToolsCoordinatorContext *context =
        [[NSWritingToolsCoordinatorContext alloc] initWithAttributedString:text
                                                                     range:NSMakeRange(1, 3)];
    if (context.range.location != 1 || context.range.length != 3 ||
        ![context.attributedString.string isEqualToString:@"draft"] ||
        context.identifier == nil || context.resolvedRange.length != 3)
        return 1;

    NSWritingToolsCoordinatorAnimationParameters *animation =
        [[NSWritingToolsCoordinatorAnimationParameters alloc] initWithDelay:-1.0
                                                                   duration:0.25];
    if (animation.delay != 0.0 || animation.duration != 0.25)
        return 2;

    WritingToolsFixtureDelegate *delegate = [[WritingToolsFixtureDelegate alloc] init];
    NSWritingToolsCoordinator *coordinator =
        [[NSWritingToolsCoordinator alloc] initWithDelegate:delegate];
    [coordinator didBeginWritingToolsSession:nil contexts:@[ context ]];
    if (coordinator.state != 1 || delegate.lastState != 1)
        return 3;
    [coordinator didEndWritingToolsSession:nil accepted:0];
    if (coordinator.state != 0 || delegate.lastState != 0)
        return 4;
    return 0;
}
