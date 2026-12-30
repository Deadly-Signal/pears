// SPDX-License-Identifier-Identifier: MIT
// Focused status-item custom-view, routing, and removal regression checks.
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSView.h>
#import <AppKit/NSMenu.h>
#import <Foundation/NSString.h>

@interface NSStatusItem (PearsStatusBatch)
- (void)performClick:(id)sender;
@end

@interface StatusBatchTarget : NSObject
@property (nonatomic) unsigned int calls;
- (void)activate:(id)sender;
@end

@implementation StatusBatchTarget
- (void)activate:(id)sender { (void)sender; self.calls++; }
@end

int main(void)
{
    NSStatusBar *bar = [[NSStatusBar alloc] init];
    NSStatusItem *item = [bar statusItemWithLength:36.0];
    if (bar == nil || item == nil || bar.numberOfStatusItems != 1)
        return 1;

    NSView *custom = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 51, 18)];
    item.view = custom;
    if (custom.superview != item.button.superview || custom.superview == nil)
        return 2;

    StatusBatchTarget *target = [[StatusBatchTarget alloc] init];
    item.target = target;
    item.action = @selector(activate:);
    [item performClick:item.button];
    if (target.calls != 1)
        return 3;

    item.enabled = NO;
    [item performClick:item.button];
    if (target.calls != 1 || !item.button.appearsDisabled)
        return 4;

    NSStatusBarButton *button = item.button;
    [bar removeStatusItem:item];
    if (bar.numberOfStatusItems != 0 || item.statusBar != nil ||
        button.superview != nil)
        return 5;
    return 0;
}
