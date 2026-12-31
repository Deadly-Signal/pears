// SPDX-License-Identifier: MIT
// Cross-link and behavioral fixture for NSTextView editing, paste and undo APIs.
#import <AppKit/NSTextView.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

static void InvokeNoArgument(id target, const char *name)
{
    SEL selector = sel_registerName(name);
    if ([target respondsToSelector:selector])
        ((void (*)(id, SEL))objc_msgSend)(target, selector);
}

int main(void)
{
    NSTextView *view = [[NSTextView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 180.0, 80.0) textContainer:nil];
    if (view == nil)
        return 1;

    view.string = @"alpha beta\ngamma";
    view.selectedRange = NSMakeRange(6, 4);
    [view insertText:@"delta"];
    if (![view.string isEqualToString:@"alpha delta\ngamma"] ||
        !NSEqualRanges(view.selectedRange, NSMakeRange(11, 0)))
        return 2;

    id undo = [view undoManager];
    if ([undo respondsToSelector:sel_registerName("undo")] &&
        [undo respondsToSelector:sel_registerName("redo")]) {
        InvokeNoArgument(view, "undo:");
        if (![view.string isEqualToString:@"alpha beta\ngamma"])
            return 8;
        InvokeNoArgument(view, "redo:");
        if (![view.string isEqualToString:@"alpha delta\ngamma"])
            return 9;
    }

    view.selectedRange = NSMakeRange(0, 5);
    [view copy:nil];
    NSString *copied = [[NSPasteboard generalPasteboard]
        stringForType:@"public.utf8-plain-text"];
    if (![copied isEqualToString:@"alpha"])
        return 3;
    view.selectedRange = NSMakeRange(view.string.length, 0);
    [view pasteAsPlainText:nil];
    if (![view.string hasSuffix:@"alpha"])
        return 4;

    view.selectedRange = NSMakeRange(view.string.length - 5, 5);
    InvokeNoArgument(view, "copy:");
    view.selectedRange = NSMakeRange(0, 0);
    InvokeNoArgument(view, "pasteAsRichText:");
    if (![view.string hasPrefix:@"alpha"])
        return 10;
    view.selectedRange = NSMakeRange(0, 5);
    [view cut:nil];
    if ([view.string hasPrefix:@"alpha"])
        return 11;

    view.selectedRange = NSMakeRange(0, 0);
    SEL marked = sel_registerName("setMarkedText:selectedRange:");
    ((void (*)(id, SEL, id, NSRange))objc_msgSend)(view, marked,
        [[NSAttributedString alloc] initWithString:@"IME"], NSMakeRange(3, 0));
    if (![view.string hasPrefix:@"IME"])
        return 5;
    SEL unmark = sel_registerName("unmarkText");
    ((void (*)(id, SEL))objc_msgSend)(view, unmark);

    view.selectedRange = NSMakeRange(0, view.string.length);
    [view deleteSelection:nil];
    if (view.string.length != 0)
        return 6;

    view.editable = NO;
    [view insertText:@"read-only"];
    if (view.string.length != 0)
        return 7;
    return 0;
}
