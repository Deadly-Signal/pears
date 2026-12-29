// SPDX-License-Identifier: MIT
// Sanity checks for NSText's text and selection state, not text rendering.
#import <AppKit/NSText.h>

int main(void)
{
    NSText *text = [[NSText alloc] initWithFrame:NSMakeRect(0.0, 0.0, 200.0, 40.0)];
    text.string = @"hello";
    text.selectedRange = NSMakeRange(1, 3);
    text.editable = YES;
    if (![text.string isEqualToString:@"hello"] ||
        !NSEqualRanges(text.selectedRange, NSMakeRange(1, 3)) ||
        !text.isEditable || !text.isSelectable || !text.isRichText)
        return 1;
    [text replaceCharactersInRange:NSMakeRange(1, 3) withString:@"i"];
    if (![text.string isEqualToString:@"hio"] ||
        !NSEqualRanges(text.selectedRange, NSMakeRange(2, 0)))
        return 2;
    text.selectedRange = NSMakeRange(99, 5);
    if (!NSEqualRanges(text.selectedRange, NSMakeRange(3, 0)))
        return 3;
    text.selectedRange = NSMakeRange(1, 2);
    [text delete:nil];
    return [text.string isEqualToString:@"h"] &&
        NSEqualRanges(text.selectedRange, NSMakeRange(1, 0)) ? 0 : 4;
}
