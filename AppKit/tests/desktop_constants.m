// SPDX-License-Identifier: MIT
// Cross-build/link the Finder's selected desktop constants and fill function.
#import <AppKit/NSDesktopConstants.h>
#import <AppKit/NSGraphics.h>

int main(void)
{
    if (NSFontWeightRegular != 0.0 ||
        NSFontWeightMedium < 0.229 || NSFontWeightMedium > 0.231 ||
        NSFontWeightSemibold < 0.299 || NSFontWeightSemibold > 0.301)
        return 1;
    if (![NSPasteboardTypeFileURL isEqualToString:@"public.file-url"] ||
        ![NSPasteboardURLReadingFileURLsOnlyKey
            isEqualToString:@"NSPasteboardURLReadingFileURLsOnlyKey"] ||
        ![NSToolbarFlexibleSpaceItemIdentifier
            isEqualToString:@"NSToolbarFlexibleSpaceItem"] ||
        ![NSToolbarSpaceItemIdentifier isEqualToString:@"NSToolbarSpaceItem"])
        return 2;
    if (![NSScrollViewWillStartLiveScrollNotification
            isEqualToString:@"NSScrollViewWillStartLiveScrollNotification"] ||
        ![NSScrollViewDidLiveScrollNotification
            isEqualToString:@"NSScrollViewDidLiveScrollNotification"] ||
        ![NSScrollViewDidEndLiveScrollNotification
            isEqualToString:@"NSScrollViewDidEndLiveScrollNotification"])
        return 3;

    NSRectFillUsingOperation(NSMakeRect(0, 0, 1, 1), NSCompositeCopy);
    NSRectFillUsingOperation(NSMakeRect(0, 0, 1, 1), NSCompositeSourceOver);
    return 0;
}
