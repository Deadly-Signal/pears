// SPDX-License-Identifier: MIT
// Minimal API and subclass cross-link fixture for NSTextView.
#import <AppKit/NSTextView.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSTextView *view = [[NSTextView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 80.0)
        textContainer:nil];
    if (view == nil || !view.isEditable || !view.isSelectable || !view.isRichText)
        return 1;

    view.string = @"text";
    view.selectedRange = NSMakeRange(1, 2);
    [view insertText:@"X"];
    if (![view.string isEqualToString:@"tXt"] ||
        !NSEqualRanges(view.selectedRange, NSMakeRange(2, 0)))
        return 2;

    view.typingAttributes = @{ @"fixture": @"value" };
    if (![view.typingAttributes[@"fixture"] isEqual:@"value"])
        return 3;
    view.textContainerInset = NSMakeSize(7.0, 9.0);
    if (!NSEqualSizes(view.textContainerInset, NSMakeSize(7.0, 9.0)))
        return 5;
    view.editable = NO;
    [view insertText:@"ignored"];
    if (![view.string isEqualToString:@"tXt"])
        return 4;
    return 0;
}
