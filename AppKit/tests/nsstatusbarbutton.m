// SPDX-License-Identifier: MIT
// Focused status-button ownership, menu, and double-action fixture.
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>

@interface StatusButtonTarget : NSObject
@property (nonatomic) NSUInteger count;
- (void)activate:(id)sender;
@end

@implementation StatusButtonTarget
- (void)activate:(id)sender { (void)sender; self.count++; }
@end

@interface NSStatusItem (StatusButtonFixture)
- (void)pearsBindStatusBar:(NSStatusBar *)bar window:(id)window
                    button:(NSStatusBarButton *)button;
@end

int main(void)
{
    NSStatusBar *bar = [NSStatusBar systemStatusBar];
    NSStatusItem *item = [[NSStatusItem alloc] init];
    NSStatusBarButton *button = [[NSStatusBarButton alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 24.0, 24.0) inStatusBar:bar];
    [item pearsBindStatusBar:bar window:nil button:button];

    SEL doubleAction = @selector(activate:);
    button.doubleAction = doubleAction;
    if (button.doubleAction != doubleAction)
        return 1;
    button.doubleAction = NULL;
    if (button.doubleAction != NULL)
        return 2;

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Status"];
    NSMenuItem *entry = [[NSMenuItem alloc] initWithTitle:@"Open"
                                                   action:NULL
                                            keyEquivalent:@""];
    [menu addItem:entry];
    button.statusMenu = menu;
    if (button.statusMenu != menu || item.menu != menu)
        return 3;
    button.statusMenu = nil;
    if (button.statusMenu != nil || item.menu != nil)
        return 4;

    StatusButtonTarget *target = [[StatusButtonTarget alloc] init];
    item.target = target;
    item.action = @selector(activate:);
    [button performClick:nil];
    if (target.count != 1)
        return 5;
    return 0;
}
