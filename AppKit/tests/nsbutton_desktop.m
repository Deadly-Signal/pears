// SPDX-License-Identifier: MIT
// Desktop NSButton/NSControl cell, action, keyboard, and sizing coverage.
#import <AppKit/NSButton.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSView.h>
#import <Foundation/NSString.h>

@interface DesktopButtonCell : NSCell
@property (nonatomic) BOOL enabledObserved;
@property (nonatomic) BOOL tracked;
- (void)setControlView:(NSControl *)controlView;
- (BOOL)trackMouse:(NSEvent *)event inRect:(NSRect)rect
            ofView:(id)view untilMouseUp:(BOOL)untilMouseUp;
@end

@implementation DesktopButtonCell
- (void)setEnabled:(BOOL)enabled
{
    [super setEnabled:enabled];
    self.enabledObserved = enabled;
}
- (void)setControlView:(NSControl *)controlView
{
    [super setControlView:controlView];
}
- (BOOL)trackMouse:(NSEvent *)event inRect:(NSRect)rect
            ofView:(id)view untilMouseUp:(BOOL)untilMouseUp
{
    (void)event;
    (void)rect;
    (void)view;
    self.tracked = untilMouseUp;
    return YES;
}
@end

@interface DesktopButtonTarget : NSObject
@property (nonatomic, strong) id sender;
- (void)activate:(id)sender;
@end

@implementation DesktopButtonTarget
- (void)activate:(id)sender { self.sender = sender; }
@end

int main(void)
{
    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 90, 24)];
    DesktopButtonCell *cell = [DesktopButtonCell new];
    button.cell = cell;
    if (button.cell != cell || cell.controlView != button || !cell.enabledObserved)
        return 1;
    [button mouseDown:nil];
    if (!cell.tracked)
        return 8;

    button.enabled = NO;
    if (cell.enabledObserved)
        return 2;
    button.enabled = YES;
    if (!cell.enabledObserved)
        return 9;

    DesktopButtonTarget *target = [DesktopButtonTarget new];
    button.target = target;
    button.action = @selector(activate:);
    [button performClick:nil];
    if (target.sender != button)
        return 3;

    button.title = @"A desktop button";
    NSSize regular = button.intrinsicContentSize;
    button.controlSize = 2;
    NSSize mini = button.intrinsicContentSize;
    if (regular.width <= 0.0 || regular.height < mini.height ||
        button.controlSize != 2)
        return 4;

    button.buttonType = NSButtonTypeSwitch;
    if (button.allowsMixedState)
        return 5;
    button.allowsMixedState = YES;
    button.buttonType = NSButtonTypeRadio;
    if (button.allowsMixedState)
        return 6;

    button.cell = nil;
    if (cell.controlView != nil)
        return 7;
    return 0;
}
