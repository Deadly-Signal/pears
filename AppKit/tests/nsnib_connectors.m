// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <Foundation/NSString.h>

@interface NibFixtureTarget : NSObject
@property (retain) id outlet;
@property (assign) id actionTarget;
@property SEL action;
- (void)performNibAction:(id)sender;
@end

@implementation NibFixtureTarget
@synthesize outlet, actionTarget, action;
- (void)performNibAction:(id)sender { (void)sender; }
@end

@interface NibFixtureControl : NSObject
@property (assign) id target;
@property SEL action;
@end
@implementation NibFixtureControl
@synthesize target, action;
@end

int main(void)
{
    NibFixtureTarget *owner = [[NibFixtureTarget alloc] init];
    NSObject *child = [[NSObject alloc] init];
    NSNibOutletConnector *outlet = [[NSNibOutletConnector alloc] init];
    outlet.source = owner;
    outlet.destination = child;
    outlet.label = @"outlet";
    [outlet establishConnection];
    if (owner.outlet != child) return 1;

    NibFixtureControl *control = [[NibFixtureControl alloc] init];
    NSNibControlConnector *action = [[NSNibControlConnector alloc] init];
    action.source = control;
    action.destination = owner;
    action.label = @"performNibAction:";
    [action establishConnection];
    if (control.target != owner || control.action != @selector(performNibAction:)) return 2;

    NSNib *invalid = [[NSNib alloc] initWithNibData:nil bundle:nil];
    if (invalid != nil) return 3;
    return 0;
}
