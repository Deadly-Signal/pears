// SPDX-License-Identifier: MIT
// Cross-link coverage for NSButton state, activation, and accessibility.
#import <AppKit/NSButton.h>
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSEvent.h>

@interface NSEvent (ButtonStateFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
@end

@interface NSButton (ButtonStateFixture)
- (NSUInteger)showsStateBy;
- (NSUInteger)highlightsBy;
- (BOOL)accessibilityPerformPress;
- (BOOL)accessibilityEnabled;
- (BOOL)accessibilityFocused;
- (id)accessibilityRole;
- (NSArray *)accessibilityActionNames;
@end

@interface ButtonStateTarget : NSObject
@property (nonatomic) NSUInteger count;
- (void)activate:(id)sender;
@end

@implementation ButtonStateTarget
- (void)activate:(id)sender { (void)sender; self.count++; }
@end

int main(void)
{
    ButtonStateTarget *target = [ButtonStateTarget new];
    NSButton *button = [NSButton buttonWithTitle:@"Run" target:target
                                           action:@selector(activate:)];
    button.buttonType = NSButtonTypeToggle;
    [button performClick:button];
    if (button.state != 1 || target.count != 1 || button.showsStateBy == 0)
        return 1;
    button.allowsMixedState = YES;
    [button setNextState];
    if (button.state != -1)
        return 2;
    button.buttonType = NSButtonTypeSwitch;
    if (button.allowsMixedState || button.state != 0)
        return 3;

    NSEvent *down = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:49];
    NSEvent *up = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyUp keyCode:49];
    [button keyDown:down];
    [button keyUp:up];
    if (button.state != 1 || target.count != 2)
        return 4;

    button.buttonType = NSButtonTypeRadio;
    if (!button.accessibilityEnabled ||
        ![button.accessibilityRole isEqual:NSAccessibilityRadioButtonRole] ||
        button.accessibilityActionNames.count == 0 ||
        ![button accessibilityPerformPress] || button.state != 1)
        return 5;
    button.enabled = NO;
    if ([button accessibilityPerformPress])
        return 6;
    return 0;
}
