// SPDX-License-Identifier: MIT
// Exercise attached sheet bookkeeping without requiring a WindowServer.
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>

@interface SheetFixtureWindow : NSWindow
@property BOOL orderedFront;
@property BOOL orderedOut;
@end

@implementation SheetFixtureWindow
- (void)makeKeyAndOrderFront:(id)sender { (void)sender; self.orderedFront = YES; }
- (void)orderOut:(id)sender { (void)sender; self.orderedOut = YES; }
@end

int main(void)
{
    SheetFixtureWindow *parent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *sheet = [[SheetFixtureWindow alloc] init];
    __block NSInteger response = -9999;
    __block unsigned int completions = 0;
    [parent beginSheet:sheet completionHandler:^(NSInteger value) {
        response = value;
        completions++;
    }];
    BOOL attached = parent.attachedSheet == sheet && sheet.sheetParent == parent &&
                    sheet.isSheet && parent.sheets.count == 1 && sheet.orderedFront;
    [parent endSheet:sheet returnCode:42];
    [parent endSheet:sheet returnCode:43];
    BOOL completed = response == 42 && completions == 1 && sheet.orderedOut &&
                     parent.attachedSheet == nil && parent.sheets.count == 0 &&
                     sheet.sheetParent == nil && !sheet.isSheet;
    return attached && completed ? 0 : 1;
}
