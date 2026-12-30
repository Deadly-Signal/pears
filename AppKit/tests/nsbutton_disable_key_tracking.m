// SPDX-License-Identifier: MIT
// Disabling a button cancels an in-flight keyboard activation.
#import <AppKit/NSButton.h>
#import <AppKit/NSEvent.h>

@interface NSEvent (PearsButtonTrackingFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
@end

@interface ButtonTrackingTarget : NSObject
@property (nonatomic) NSUInteger activationCount;
- (void)activate:(id)sender;
@end

@implementation ButtonTrackingTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.activationCount++;
}
@end

int main(void)
{
    NSButton *button = [[NSButton alloc] initWithFrame:NSZeroRect];
    ButtonTrackingTarget *target = [ButtonTrackingTarget new];
    button.target = target;
    button.action = @selector(activate:);

    NSEvent *down = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:49];
    NSEvent *up = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyUp keyCode:49];
    [button keyDown:down];
    button.enabled = NO;
    button.enabled = YES;
    [button keyUp:up];
    if (target.activationCount != 0)
        return 1;

    [button keyDown:down];
    [button keyUp:up];
    if (target.activationCount != 1)
        return 2;
    return 0;
}
