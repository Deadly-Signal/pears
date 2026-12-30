// SPDX-License-Identifier: MIT
// Cross-link NSControl value/target state and NSButton properties.
#import <AppKit/NSButton.h>
#import <AppKit/NSEvent.h>

@interface NSEvent (PearsControlFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end

@interface PearsControlTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)activate:(id)sender;
@end

@implementation PearsControlTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.calls++;
}
@end

int main(void)
{
    NSControl *control = [[NSControl alloc] initWithFrame:NSMakeRect(0, 0, 40, 20)];
    PearsControlTarget *target = [[PearsControlTarget alloc] init];
    if (control == nil || !control.isEnabled)
        return 1;
    control.target = target;
    control.action = @selector(activate:);
    control.tag = 73;
    control.stringValue = @"desktop";
    if (control.target != target || control.tag != 73 ||
        ![control.stringValue isEqualToString:@"desktop"])
        return 2;

    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 80, 24)];
    button.target = target;
    button.action = @selector(activate:);
    button.title = @"Open";
    button.alternateTitle = @"Opening";
    button.state = 1;
    button.imagePosition = NSImageRight;
    if (button == nil || !button.isBordered || button.state != 1 ||
        ![button.title isEqualToString:@"Open"] ||
        ![button.alternateTitle isEqualToString:@"Opening"] ||
        button.imagePosition != NSImageRight)
        return 3;
    [button performClick:nil];
    if (target.calls != 1)
        return 4;

    NSEvent *down = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown
        keyCode:0 location:NSMakePoint(10, 10) button:0];
    NSEvent *outside = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDragged
        keyCode:0 location:NSMakePoint(100, 10) button:0];
    NSEvent *upOutside = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseUp
        keyCode:0 location:NSMakePoint(100, 10) button:0];
    [button mouseDown:down];
    [button mouseDragged:outside];
    [button mouseUp:upOutside];
    if (target.calls != 1)
        return 5;

    NSEvent *upInside = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseUp
        keyCode:0 location:NSMakePoint(10, 10) button:0];
    [button mouseDown:down];
    [button mouseDragged:outside];
    [button mouseDragged:down];
    [button mouseUp:upInside];
    if (target.calls != 2)
        return 6;

    button.enabled = NO;
    [button performClick:nil];
    [button mouseDown:down];
    [button mouseUp:upInside];
    return target.calls == 2 ? 0 : 7;
}
