// SPDX-License-Identifier: MIT
// Cross-link NSControl value/target state and NSButton properties.
#import <AppKit/NSButton.h>
#import <AppKit/NSEvent.h>

@interface NSEvent (PearsControlFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end

@interface PearsControlTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)activate:(id)sender;
@end

@interface PearsControlResponder : NSResponder
@property (nonatomic) NSInteger calls;
- (void)activate:(id)sender;
@end

@implementation PearsControlResponder
- (void)activate:(id)sender
{
    (void)sender;
    self.calls++;
}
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
    control.enabled = NO;
    if (control.isEnabled)
        return 25;
    control.enabled = YES;
    if (!control.isEnabled)
        return 26;
    control.integerValue = 42;
    if (control.integerValue != 42 || control.intValue != 42 ||
        control.doubleValue != 42.0 || control.floatValue != 42.0f)
        return 21;
    control.doubleValue = 17.5;
    if (control.doubleValue != 17.5)
        return 22;

    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 80, 24)];
    button.target = target;
    button.action = @selector(activate:);
    button.title = @"Open";
    button.alternateTitle = @"Opening";
    button.state = 1;
    button.imagePosition = NSImageRight;
    button.bezelStyle = NSRoundedBezelStyle;
    if (button == nil || !button.isBordered || button.state != 1 ||
        ![button.title isEqualToString:@"Open"] ||
        ![button.alternateTitle isEqualToString:@"Opening"] ||
        button.imagePosition != NSImageRight ||
        button.bezelStyle != NSBezelStyleRounded)
        return 3;
    button.bezelStyle = NSTexturedRoundedBezelStyle;
    if (button.bezelStyle != NSBezelStyleTexturedRounded)
        return 4;
    button.bezelStyle = NSBezelStyleRecessed;
    if (button.bezelStyle != NSRecessedBezelStyle)
        return 5;
    button.bezelStyle = 99;
    if (button.bezelStyle != NSBezelStyleAutomatic)
        return 6;
    button.imagePosition = NSImageAbove;
    if (button.imagePosition != NSImageAbove)
        return 16;
    button.imagePosition = NSImageBelow;
    if (button.imagePosition != NSImageBelow)
        return 17;
    button.imagePosition = NSImageOverlaps;
    if (button.imagePosition != NSImageOverlaps)
        return 18;
    button.imagePosition = NSNoImage;
    if (button.imagePosition != NSNoImage)
        return 19;
    button.imagePosition = NSImageLeft;
    [button performClick:nil];
    if (target.calls != 1)
        return 7;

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
        return 8;

    NSEvent *upInside = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseUp
        keyCode:0 location:NSMakePoint(10, 10) button:0];
    [button mouseDown:down];
    [button mouseDragged:outside];
    [button mouseDragged:down];
    [button mouseUp:upInside];
    if (target.calls != 2)
        return 9;

    NSEvent *spaceDown = [[NSEvent alloc]
        initPearsWithType:NSEventTypeKeyDown keyCode:49];
    NSEvent *spaceUp = [[NSEvent alloc]
        initPearsWithType:NSEventTypeKeyUp keyCode:49];
    if (![button acceptsFirstResponder] || ![button becomeFirstResponder])
        return 10;
    [button keyDown:spaceDown];
    [button keyDown:spaceDown];
    if (target.calls != 2)
        return 11;
    [button keyUp:spaceUp];
    if (target.calls != 3)
        return 12;

    [button keyDown:spaceDown];
    button.hidden = YES;
    [button keyUp:spaceUp];
    if (target.calls != 3)
        return 14;
    [button keyDown:spaceDown];
    button.hidden = NO;
    [button keyUp:spaceUp];
    if (target.calls != 3)
        return 15;

    button.enabled = NO;
    [button performClick:nil];
    [button mouseDown:down];
    [button mouseUp:upInside];
    [button keyDown:spaceDown];
    [button keyUp:spaceUp];
    if (target.calls != 3 || [button acceptsFirstResponder])
        return 13;
    if (![control sendAction:@selector(activate:) to:target] ||
        target.calls != 4 ||
        [control sendAction:NULL to:target] ||
        [control sendAction:@selector(activate:) to:nil])
        return 20;
    PearsControlResponder *responder = [[PearsControlResponder alloc] init];
    control.nextResponder = responder;
    control.target = nil;
    [control performClick:nil];
    if (responder.calls != 1 || target.calls != 4 ||
        [control sendAction:@selector(activate:) to:control])
        return 23;
    control.enabled = NO;
    [control performClick:nil];
    if (responder.calls != 1 || target.calls != 4)
        return 24;
    return 0;
}
