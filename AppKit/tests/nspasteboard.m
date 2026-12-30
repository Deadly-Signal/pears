// SPDX-License-Identifier: MIT
// Exercise the bounded in-process pasteboard state model.
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSNumber.h>

int main(void)
{
    NSPasteboard *pasteboard = [NSPasteboard pasteboardWithName:@"NSPasteboardTest"];
    if (pasteboard == nil || pasteboard != [NSPasteboard pasteboardWithName:@"NSPasteboardTest"])
        return 1;
    if ([NSPasteboard generalPasteboard] != [NSPasteboard generalPasteboard])
        return 7;
    long long initialCount = pasteboard.changeCount;
    if ([pasteboard declareTypes:@[@"public.utf8-plain-text"] owner:nil] != initialCount + 1)
        return 2;
    if (![pasteboard setString:@"local value" forType:@"public.utf8-plain-text"])
        return 3;
    if (![[pasteboard stringForType:@"public.utf8-plain-text"] isEqualToString:@"local value"])
        return 4;
    if (![pasteboard setPropertyList:@[@"entry"] forType:@"public.test-list"])
        return 8;
    if (![[pasteboard propertyListForType:@"public.test-list"] isEqual:@[@"entry"]])
        return 9;
    if (![[pasteboard availableTypeFromArray:@[@"public.missing", @"public.test-list"]]
        isEqualToString:@"public.test-list"])
        return 10;
    if ([pasteboard.types count] != 2)
        return 5;
    long long beforeAdd = pasteboard.changeCount;
    if ([pasteboard addTypes:@[@"public.test-list", @"public.test-data",
                               @"public.test-data", @42] owner:nil] != beforeAdd + 1)
        return 11;
    if ([pasteboard.types count] != 3 ||
        ![[pasteboard availableTypeFromArray:@[@"public.test-data"]]
            isEqualToString:@"public.test-data"])
        return 12;
    if ([pasteboard addTypes:@[@"public.test-data"] owner:nil] != beforeAdd + 1)
        return 13;
    if (![[pasteboard propertyListForType:@"public.test-list"] isEqual:@[@"entry"]])
        return 14;
    if ([pasteboard declareTypes:@[@"public.replacement"] owner:nil] != beforeAdd + 2 ||
        [pasteboard.types count] != 1 ||
        [pasteboard propertyListForType:@"public.test-list"] != nil)
        return 15;
    long long beforeClear = pasteboard.changeCount;
    if ([pasteboard clearContents] != beforeClear + 1 || [pasteboard.types count] != 0)
        return 6;
    return 0;
}
