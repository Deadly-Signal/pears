// SPDX-License-Identifier: MIT
// Focused status-button ownership, menu, and double-action fixture.
#import <AppKit/NSStatusBarButton.h>
#import <AppKit/NSStatusItem.h>
#import <AppKit/NSStatusBar.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSAttributedString.h>
#import <dispatch/dispatch.h>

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
    __block NSStatusBar *__strong *concurrentBars =
        (NSStatusBar *__strong *)calloc(8, sizeof(NSStatusBar *));
    if (concurrentBars == NULL)
        return 17;
    dispatch_apply(8, dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0),
                   ^(size_t index) {
                       concurrentBars[index] = [NSStatusBar systemStatusBar];
                   });
    for (NSUInteger index = 0; index < 8; index++) {
        if (concurrentBars[index] != bar)
            return 16;
    }
    free(concurrentBars);

    NSStatusItem *item = [[NSStatusItem alloc] init];
    NSStatusBarButton *button = [[NSStatusBarButton alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 24.0, 24.0) inStatusBar:bar];
    [item pearsBindStatusBar:bar window:nil button:button];

    button.title = @"Network";
    if (![button.title isEqualToString:@"Network"] ||
        ![item.title isEqualToString:@"Network"])
        return 9;
    item.title = @"Connected";
    if (![button.title isEqualToString:@"Connected"])
        return 10;
    NSAttributedString *attributedTitle =
        [[NSAttributedString alloc] initWithString:@"Secure"];
    button.attributedTitle = attributedTitle;
    if (![button.attributedTitle.string isEqualToString:@"Secure"] ||
        ![item.title isEqualToString:@"Secure"])
        return 11;
    button.attributedTitle = nil;
    if (![item.title isEqualToString:@""])
        return 12;

    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(16.0, 16.0)];
    button.image = image;
    if (button.image != image || item.image != image)
        return 6;
    NSImage *alternateImage = [[NSImage alloc] initWithSize:NSMakeSize(12.0, 12.0)];
    button.alternateImage = alternateImage;
    if (button.alternateImage != alternateImage || item.alternateImage != alternateImage)
        return 7;
    button.alternateImage = nil;
    if (button.alternateImage != nil || item.alternateImage != nil)
        return 8;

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
    button.statusMenu = menu;
    if (item.menu != menu)
        return 13;
    button.statusMenu = nil;
    if (button.statusMenu != nil || item.menu != nil)
        return 4;

    button.appearsDisabled = 1;
    if (!button.appearsDisabled || button.enabled)
        return 14;
    button.appearsDisabled = 0;
    if (button.appearsDisabled || !button.enabled)
        return 15;

    StatusButtonTarget *target = [[StatusButtonTarget alloc] init];
    item.target = target;
    item.action = @selector(activate:);
    [button performClick:nil];
    if (target.count != 1)
        return 5;
    return 0;
}
