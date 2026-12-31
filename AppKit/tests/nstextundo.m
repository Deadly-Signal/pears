// SPDX-License-Identifier: MIT
#import <AppKit/NSUndoTextOperation.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSUndoTyping *typing = [[NSUndoTyping alloc]
        initWithAffectedRange:NSMakeRange(4, 1)
        textStorage:nil undoManager:nil replacementRange:NSMakeRange(4, 1)];
    if (typing == nil || ![typing isSupportingCoalescing] ||
        !NSEqualRanges(typing.affectedRange, NSMakeRange(4, 1))) return 1;
    BOOL joined = [typing coalesceAffectedRange:NSMakeRange(5, 1)
        replacementRange:NSMakeRange(5, 1) selectedRange:NSMakeRange(6, 0)
        text:@"x"];
    if (!joined || !NSEqualRanges(typing.affectedRange, NSMakeRange(4, 2))) return 2;
    BOOL separated = [typing coalesceAffectedRange:NSMakeRange(10, 1)
        replacementRange:NSMakeRange(10, 1) selectedRange:NSMakeRange(11, 0)
        text:@"y"];
    if (separated) return 3;

    NSUndoTyping *invalid = [[NSUndoTyping alloc]
        initWithAffectedRange:NSMakeRange(2, 1)
        textStorage:nil undoManager:nil replacementRange:NSMakeRange(2, 1)];
    if ([invalid coalesceAffectedRange:NSMakeRange(3, 1)
            replacementRange:NSMakeRange(3, 1)
            selectedRange:NSMakeRange(4, 0) text:@42]) return 4;
    if ([invalid coalesceAffectedRange:NSMakeRange(3, 1)
            replacementRange:NSMakeRange(3, 1)
            selectedRange:NSMakeRange(99, 0) text:@"z"]) return 5;
    if ([invalid coalesceAffectedRange:NSMakeRange(3, 1)
            replacementRange:NSMakeRange(3, 1)
            selectedRange:NSMakeRange(4, 0) text:@"z"]) return 6;
    return NSEqualRanges(invalid.affectedRange, NSMakeRange(2, 2)) ? 0 : 7;
}
