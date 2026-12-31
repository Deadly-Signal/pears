// SPDX-License-Identifier: MIT
// Minimal target/action and view-attachment fixture for gesture recognizers.
#import <AppKit/NSGestureRecognizer.h>
#import <AppKit/NSView.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

@interface GestureActionProbe : NSObject
@property (nonatomic) NSUInteger actionCount;
- (void)recognized:(id)sender;
@end

@implementation GestureActionProbe
- (void)recognized:(id)sender { (void)sender; self.actionCount++; }
@end

int main(void)
{
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    GestureActionProbe *probe = [[GestureActionProbe alloc] init];
    NSClickGestureRecognizer *recognizer =
        [[NSClickGestureRecognizer alloc] initWithTarget:probe action:@selector(recognized:)];
    [view addGestureRecognizer:recognizer];
    if (view.gestureRecognizers.count != 1 || recognizer.view != view)
        return 1;

    NSEvent *down = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown
        location:NSMakePoint(10, 12) modifierFlags:0 timestamp:1 windowNumber:0
        context:nil eventNumber:1 clickCount:1 pressure:0];
    NSEvent *up = [NSEvent mouseEventWithType:NSEventTypeLeftMouseUp
        location:NSMakePoint(10, 12) modifierFlags:0 timestamp:1.1 windowNumber:0
        context:nil eventNumber:2 clickCount:1 pressure:0];
    [view mouseDown:down];
    [view mouseUp:up];
    if (recognizer.state != NSGestureRecognizerStateEnded || probe.actionCount != 1)
        return 2;
    [view removeGestureRecognizer:recognizer];
    if (view.gestureRecognizers.count != 0 || recognizer.view != nil)
        return 3;
    return 0;
}
