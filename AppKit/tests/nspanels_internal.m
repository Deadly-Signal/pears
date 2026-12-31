// SPDX-License-Identifier: MIT
#import <AppKit/NSSavePanelCustomAction.h>
#import <AppKit/NSMovePanel.h>

int main(void)
{
    NSSavePanelCustomAction *action =
        [NSSavePanelCustomAction actionWithIdentifier:@"export"
                                        localizedTitle:@"Export"];
    action.supportsMultipleItems = YES;
    action.supportedContentTypes = @[];
    if (![action.identifier isEqualToString:@"export"] ||
        ![action.localizedTitle isEqualToString:@"Export"] ||
        !action.supportsMultipleItems)
        return 1;

    NSMovePanel *panel = [NSMovePanel movePanel];
    panel.fileName = @"item";
    if (![panel.fileName isEqualToString:@"item"])
        return 2;
    return 0;
}
