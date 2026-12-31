// SPDX-License-Identifier: MIT
#import <AppKit/NSPDFPanel.h>
#import <AppKit/NSPDFInfo.h>
#import <assert.h>

int main(void)
{
    NSPDFPanel *panel = [NSPDFPanel panel];
    panel.options = 9;
    panel.defaultButtonTitle = @"Save";
    panel.cancelButtonTitle = @"Cancel";
    assert(panel.options == 9);
    assert([panel.defaultButtonTitle isEqualToString:@"Save"]);
    NSPDFInfo *info = [[NSPDFInfo alloc] init];
    __block BOOL completed = NO;
    [panel beginSheetWithPDFInfo:info modalForWindow:nil completionHandler:^(NSPDFInfo *result) {
        assert(result == info);
        completed = YES;
    }];
    assert(completed);
    return 0;
}
