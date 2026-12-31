// SPDX-License-Identifier: MIT
#import <AppKit/NSViewTextAttachmentCell.h>

int main(void)
{
    NSViewTextAttachmentCell *cell = [[NSViewTextAttachmentCell alloc] init];
    NSViewTextAttachmentCellHelper *helper =
        [[NSViewTextAttachmentCellHelper alloc] initWithView:nil
                                               layoutManager:nil
                                              characterIndex:4
                                              attachmentCell:cell];
    if (![cell usesTextAttachmentView] || [cell wantsToTrackMouse] ||
        [helper view] != nil)
        return 1;

    NSImageKitViewTextAttachmentCellHelper *imageHelper =
        [[NSImageKitViewTextAttachmentCellHelper alloc] initWithView:nil
                                                       layoutManager:nil
                                                      characterIndex:9
                                                      attachmentCell:cell];
    if ([imageHelper characterIndex] != 9)
        return 2;
    [imageHelper setCharacterIndex:11];
    if ([imageHelper characterIndex] != 11)
        return 3;
    return 0;
}
